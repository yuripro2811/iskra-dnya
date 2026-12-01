import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import '../models/app_models.dart';

class AmbientAudioService {
  final AudioPlayer _player = AudioPlayer();
  static final Map<SoundscapeType, Uint8List> _cache = {};

  bool isPlaying = false;
  SoundscapeType? activeType;

  Uint8List _getWavFor(SoundscapeType type) {
    if (_cache.containsKey(type)) return _cache[type]!;
    const int sampleRate = 16000;
    const int durationSeconds = 4;
    const int numSamples = sampleRate * durationSeconds;
    final bytes = ByteData(44 + numSamples * 2);

    void writeStr(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeStr(0, 'RIFF');
    bytes.setUint32(4, 36 + numSamples * 2, Endian.little);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeStr(36, 'data');
    bytes.setUint32(40, numSamples * 2, Endian.little);

    final rng = math.Random(type.index + 77);
    double smoothNoise = 0.0;

    for (int i = 0; i < numSamples; i++) {
      final double t = i / sampleRate;
      final double white = rng.nextDouble() * 2.0 - 1.0;
      double signal = 0.0;

      switch (type) {
        case SoundscapeType.tokyoCity:
          smoothNoise = smoothNoise * 0.96 + white * 0.04;
          final hum = math.sin(2 * math.pi * 65 * t) * 0.14 +
              math.sin(2 * math.pi * 130.8 * t) * 0.07;
          signal = smoothNoise * 0.55 + hum;
          break;

        case SoundscapeType.nightSkyCrickets:
          smoothNoise = smoothNoise * 0.98 + white * 0.02;
          final pulse = (math.sin(2 * math.pi * 3.5 * t) > 0.35) ? 1.0 : 0.0;
          final chirp = math.sin(2 * math.pi * 4100 * t) *
              math.sin(2 * math.pi * 28 * t) *
              pulse *
              0.12;
          signal = smoothNoise * 0.25 + chirp;
          break;

        case SoundscapeType.waterfall:
          smoothNoise = smoothNoise * 0.82 + white * 0.18;
          final rumble = math.sin(2 * math.pi * 55 * t) * 0.1;
          signal = smoothNoise * 0.45 + rumble;
          break;

        case SoundscapeType.fjordWind:
          smoothNoise = smoothNoise * 0.93 + white * 0.07;
          final gust = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(2 * math.pi * 0.25 * t));
          final whistle =
              math.sin(2 * math.pi * (280 + 40 * math.sin(t)) * t) * 0.05;
          signal = (smoothNoise * 0.6 + whistle) * gust;
          break;

        case SoundscapeType.oceanWaves:
          smoothNoise = smoothNoise * 0.89 + white * 0.11;
          final waveEnv =
              math.pow(0.5 + 0.5 * math.sin(2 * math.pi * 0.25 * t), 2).toDouble();
          signal = smoothNoise * (0.18 + 0.45 * waveEnv);
          break;

        case SoundscapeType.forestBirds:
          smoothNoise = smoothNoise * 0.95 + white * 0.05;
          final birdWindow = (t % 2.0 > 0.3 && t % 2.0 < 0.75) ? 1.0 : 0.0;
          final freq = 2200 + 600 * math.sin(2 * math.pi * 9 * t);
          final bird = math.sin(2 * math.pi * freq * t) * birdWindow * 0.09;
          signal = smoothNoise * 0.3 + bird;
          break;

        case SoundscapeType.cityBells:
          smoothNoise = smoothNoise * 0.94 + white * 0.06;
          final decay = math.exp(-(t % 4.0) * 1.1);
          final bell = (math.sin(2 * math.pi * 440 * t) * 0.14 +
                  math.sin(2 * math.pi * 880 * t) * 0.06) *
              decay;
          signal = smoothNoise * 0.3 + bell;
          break;

        case SoundscapeType.tibetanBowl:
          final env = 0.65 + 0.35 * math.sin(2 * math.pi * 0.25 * t);
          final bowl = math.sin(2 * math.pi * 174 * t) * 0.18 +
              math.sin(2 * math.pi * 348 * t) * 0.08 +
              math.sin(2 * math.pi * 522 * t) * 0.04;
          signal = bowl * env;
          break;
      }

      const int fadeSamples = 800;
      if (i < fadeSamples) {
        signal *= i / fadeSamples;
      } else if (i > numSamples - fadeSamples) {
        signal *= (numSamples - i) / fadeSamples;
      }

      final int pcm = (signal.clamp(-0.95, 0.95) * 32767).round();
      bytes.setInt16(44 + i * 2, pcm, Endian.little);
    }

    final result = bytes.buffer.asUint8List();
    _cache[type] = result;
    return result;
  }

  Future<void> toggle(SoundscapeType type) async {
    try {
      if (isPlaying && activeType == type) {
        await _player.stop();
        isPlaying = false;
      } else {
        final wav = _getWavFor(type);
        await _player.stop();
        await _player.setReleaseMode(ReleaseMode.loop);
        await _player.play(BytesSource(wav));
        isPlaying = true;
        activeType = type;
      }
    } catch (_) {
      if (isPlaying && activeType == type) {
        isPlaying = false;
      } else {
        isPlaying = true;
        activeType = type;
      }
    }
  }

  Future<void> stop() async {
    if (!isPlaying) return;
    try {
      await _player.stop();
    } catch (_) {}
    isPlaying = false;
  }

  void dispose() {
    _player.dispose();
  }
}
