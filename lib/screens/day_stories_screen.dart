import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';
import '../services/ambient_audio_service.dart';
import '../services/storage_service.dart';

class DayStoriesScreen extends StatefulWidget {
  final DailyEdition day;
  final AmbientAudioService audio;
  final VoidCallback onDayCompleted;

  const DayStoriesScreen({
    super.key,
    required this.day,
    required this.audio,
    required this.onDayCompleted,
  });

  @override
  State<DayStoriesScreen> createState() => _DayStoriesScreenState();
}

class _DayStoriesScreenState extends State<DayStoriesScreen> {
  int _step = 0;
  bool _showTranslation = false;

  // TTS для иностранной фразы на 3-й карточке
  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;

  // PNG-открытка
  final GlobalKey _postcardKey = GlobalKey();
  bool _isExportingCard = false;

  // Новый 3-шаговый Мост Действия на 4-й карточке
  bool _isDeepMode = false; // false = 2 мин импульс, true = 10 мин глубокий шаг
  String _selectedWhen = 'Прямо сейчас';
  String _selectedWhere = 'здесь и сейчас';
  int _timerSecondsRemaining = 120;
  bool _timerRunning = false;
  bool _timerFinished = false;
  Timer? _actionTimer;

  late final TextEditingController _reflectionController;

  @override
  void initState() {
    super.initState();
    final existingNote = StorageService.instance.reflections[widget.day.dayNumber] ?? '';
    _reflectionController = TextEditingController(text: existingNote);
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _tts.setErrorHandler((_) {
        if (mounted) setState(() => _isSpeaking = false);
      });
    } catch (_) {}
  }

  Future<void> _speakPhrase({required bool slow}) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(widget.day.phrase.ttsLocale);
      await _tts.setSpeechRate(slow ? 0.28 : 0.48);
      if (mounted) setState(() => _isSpeaking = true);
      await _tts.speak(widget.day.phrase.original);
    } catch (_) {
      if (mounted) {
        setState(() => _isSpeaking = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Озвучка недоступна для этого языка на устройстве — ориентируйся по транскрипции.'),
          ),
        );
      }
    }
  }

  void _switchActionMode(bool deep) {
    _actionTimer?.cancel();
    setState(() {
      _isDeepMode = deep;
      _timerRunning = false;
      _timerFinished = false;
      _timerSecondsRemaining = deep ? 600 : 120;
    });
  }

  void _toggleActionTimer() {
    HapticFeedback.selectionClick();
    if (_timerRunning) {
      _actionTimer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }

    setState(() => _timerRunning = true);
    _actionTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_timerSecondsRemaining <= 1) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _timerSecondsRemaining = 0;
          _timerRunning = false;
          _timerFinished = true;
        });
      } else {
        setState(() {
          _timerSecondsRemaining -= 1;
        });
      }
    });
  }

  Future<void> _sharePostcardPng() async {
    if (_isExportingCard) return;
    setState(() => _isExportingCard = true);
    try {
      final boundary =
          _postcardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
        final ByteData? byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final Uint8List pngBytes = byteData.buffer.asUint8List();
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/iskra_day_${widget.day.dayNumber}.png');
          await file.writeAsBytes(pngBytes);

          await Share.shareXFiles(
            [XFile(file.path)],
            text:
                '✨ Искра Дня • День ${widget.day.dayNumber} (${widget.day.locationName})
${widget.day.quoteText} — ${widget.day.quoteAuthor}',
          );
          return;
        }
      }
    } catch (_) {
      // Fallback к текстовому шарингу
    } finally {
      if (mounted) setState(() => _isExportingCard = false);
    }

    final fallbackText =
        '✨ Искра Дня • День ${widget.day.dayNumber} (${widget.day.locationName})
'
        '${widget.day.quoteText} — ${widget.day.quoteAuthor}';
    await Share.share(fallbackText);
  }

  Future<void> _finishDayAction() async {
    HapticFeedback.mediumImpact();
    _actionTimer?.cancel();

    final modeLabel = _isDeepMode ? '🔥 Глубокий шаг (10 мин)' : '⚡ Быстрый импульс (2 мин)';
    final triggerText = '$_selectedWhen • $_selectedWhere';

    await StorageService.instance.completeDayWithAction(
      day: widget.day,
      modeLabel: modeLabel,
      commitmentTrigger: triggerText,
      outcomeNote: _reflectionController.text,
    );

    widget.onDayCompleted();
    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 18),
            const Text('🏆', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 10),
            Text(
              'День ${widget.day.dayNumber} завершён!',
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Артефакт дня сохранён в твоём Паспорте, а фраза добавлена в интервальный тренажёр (1 → 3 → 7 дней).',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_clock, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.day.dayNumber < 90
                          ? 'День ${widget.day.dayNumber + 1} откроется ровно в 00:00 новых суток — возвращайся завтра!'
                          : 'Ты прошёл весь 90-дневный маршрут! Поздравляем с вершиной!',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Вернуться на карту пути',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _actionTimer?.cancel();
    _tts.stop();
    widget.audio.stop();
    _reflectionController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_step < 3) {
      setState(() => _step++);
    }
  }

  void _prevStep() {
    if (_step > 0) {
      setState(() => _step--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stepTitles = [
      '1/4 • Место и атмосфера',
      '2/4 • История и смысл',
      '3/4 • Фраза языка мира',
      '4/4 • Мост действия',
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: List.generate(4, (index) {
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: index <= _step
                            ? AppColors.primary
                            : AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMain),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ДЕНЬ ${widget.day.dayNumber} • ${widget.day.countryName.toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: AppColors.accent,
                          ),
                        ),
                        Text(
                          stepTitles[_step],
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () async {
                      await widget.audio.toggle(widget.day.soundscape);
                      if (mounted) setState(() {});
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: widget.audio.isPlaying
                            ? AppColors.primary
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: widget.audio.isPlaying
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.audio.isPlaying
                                ? Icons.graphic_eq
                                : Icons.volume_off_outlined,
                            size: 16,
                            color: widget.audio.isPlaying
                                ? Colors.white
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.audio.isPlaying ? 'Звук вкл' : 'Атмосфера',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: widget.audio.isPlaying
                                  ? Colors.white
                                  : AppColors.textMain,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: _buildStepBody(_step),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: _prevStep,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 15),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(Icons.arrow_back,
                          color: AppColors.textMain),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  if (_step < 3)
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _nextStep,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          _step == 0
                              ? 'Читать историю дня →'
                              : _step == 1
                                  ? 'Изучить фразу дня →'
                                  : 'Перейти к мосту действия →',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBody(int step) {
    switch (step) {
      case 0:
        return _buildCard1Atmosphere();
      case 1:
        return _buildCard2Story();
      case 2:
        return _buildCard3Phrase();
      default:
        return _buildCard4ActionBridge();
    }
  }

  Widget _buildCard1Atmosphere() {
    return SingleChildScrollView(
      key: const ValueKey('card1'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            key: _postcardKey,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                height: 430,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.day.fallbackGradient,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: widget.day.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: widget.day.fallbackGradient,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.28),
                            Colors.black.withOpacity(0.12),
                            Colors.black.withOpacity(0.84),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.45),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${widget.day.flagEmoji} ${widget.day.locationName}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.gold.withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'День ${widget.day.dayNumber}',
                                  style: const TextStyle(
                                    color: AppColors.primaryDark,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            widget.day.quoteText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              height: 1.32,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '— ${widget.day.quoteAuthor}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Искра Дня',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.65),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await widget.audio.toggle(widget.day.soundscape);
                    if (mounted) setState(() {});
                  },
                  icon: Icon(
                    widget.audio.isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_fill,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    widget.audio.isPlaying
                        ? 'Пауза звука'
                        : widget.day.soundscape.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 12),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _isExportingCard ? null : _sharePostcardPng,
                icon: _isExportingCard
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share_outlined,
                        color: AppColors.accent, size: 19),
                label: const Text(
                  'Открытка PNG',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard2Story() {
    return SingleChildScrollView(
      key: const ValueKey('card2'),
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${widget.day.personName} • ${widget.day.personRole}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.day.storyTitle,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 16),
            ...widget.day.storyParagraphs.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  p,
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textMain,
                    height: 1.62,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F2EA),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.gold.withOpacity(0.5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('💡', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.day.keyTakeaway,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard3Phrase() {
    final phrase = widget.day.phrase;
    return SingleChildScrollView(
      key: const ValueKey('card3'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () => setState(() => _showTranslation = !_showTranslation),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _showTranslation ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color:
                      _showTranslation ? AppColors.primary : AppColors.border,
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${widget.day.flagEmoji} ${phrase.language.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: _showTranslation
                              ? Colors.white70
                              : AppColors.accent,
                        ),
                      ),
                      Icon(
                        Icons.flip,
                        size: 20,
                        color: _showTranslation
                            ? Colors.white70
                            : AppColors.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _showTranslation ? phrase.translation : phrase.original,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color:
                          _showTranslation ? Colors.white : AppColors.textMain,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _showTranslation
                        ? 'Оригинал: ${phrase.original}'
                        : phrase.transcription,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _showTranslation
                          ? AppColors.gold
                          : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _showTranslation
                        ? 'Нажми, чтобы вернуться к оригиналу'
                        : 'Нажми на карточку, чтобы открыть перевод',
                    style: TextStyle(
                      fontSize: 12,
                      color: _showTranslation
                          ? Colors.white60
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Кнопки живого произношения иностранной фразы
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  onPressed: () => _speakPhrase(slow: false),
                  icon: Icon(
                    _isSpeaking ? Icons.graphic_eq : Icons.volume_up_rounded,
                  ),
                  label: const Text(
                    'Послушать произношение',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: () => _speakPhrase(slow: true),
                  icon: const Text('🐢', style: TextStyle(fontSize: 16)),
                  label: const Text(
                    'Медленно',
                    style: TextStyle(
                        color: AppColors.textMain, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '💬 Живой диалог в ситуации',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  phrase.dialogue,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.55,
                    color: AppColors.textMain,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Переработанный Мост от вдохновения к действию (3 шага)
  Widget _buildCard4ActionBridge() {
    final activeTask = _isDeepMode
        ? widget.day.deepChallenge10Min
        : widget.day.quickChallenge2Min;
    final totalSecs = _isDeepMode ? 600 : 120;
    final progress = 1.0 - (_timerSecondsRemaining / totalSecs);
    final mins = (_timerSecondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_timerSecondsRemaining % 60).toString().padLeft(2, '0');

    final whereOptions = ['здесь и сейчас', 'дома', 'на работе', 'на прогулке'];

    return SingleChildScrollView(
      key: const ValueKey('card4'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ШАГ 1: Адаптивный выбор уровня энергии
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ШАГ 1 • ВЫБЕРИ СВОЙ УРОВЕНЬ ЭНЕРГИИ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _modeSelectorTile(
                        selected: !_isDeepMode,
                        title: '⚡ Импульс 2 мин',
                        subtitle: 'Микро-действие сейчас',
                        onTap: () => _switchActionMode(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _modeSelectorTile(
                        selected: _isDeepMode,
                        title: '🔥 Глубокий 10 мин',
                        subtitle: 'Полное погружение',
                        onTap: () => _switchActionMode(true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F2EA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    activeTask,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ШАГ 2: Контракт намерения (Когда и Где)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ШАГ 2 • КОНТРАКТ НАМЕРЕНИЯ (КОГДА И ГДЕ)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: widget.day.actionTriggerChips.map((chip) {
                    final sel = _selectedWhen == chip;
                    return ChoiceChip(
                      label: Text(chip),
                      selected: sel,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: sel ? Colors.white : AppColors.textMain,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _selectedWhen = chip),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: whereOptions.map((loc) {
                    final sel = _selectedWhere == loc;
                    return ChoiceChip(
                      label: Text(loc),
                      selected: sel,
                      selectedColor: AppColors.accent,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: sel ? Colors.white : AppColors.textMain,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _selectedWhere = loc),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Text('✍️', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Моё слово себе: «Я выполню это ${_selectedWhen.toLowerCase()} ($_selectedWhere)».',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ШАГ 3: Живой таймер действия и фиксация следа
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ШАГ 3 • ТАЙМЕР ДЕЙСТВИЯ И СЛЕД ДНЯ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            strokeWidth: 6,
                            backgroundColor: AppColors.border,
                            color: _timerFinished
                                ? AppColors.gold
                                : AppColors.primary,
                          ),
                          Text(
                            _timerFinished ? '✓' : '$mins:$secs',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: _timerFinished ? 24 : 15,
                              color: AppColors.textMain,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _timerFinished
                                ? 'Отлично! Время действия завершено.'
                                : _timerRunning
                                    ? 'Фокус включён — действуй спокойно'
                                    : 'Запусти таймер прямо сейчас или отметь после выполнения',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _toggleActionTimer,
                            icon: Icon(
                              _timerRunning ? Icons.pause : Icons.play_arrow,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              _timerRunning
                                  ? 'Пауза'
                                  : _timerFinished
                                      ? 'Запустить заново'
                                      : 'Запустить таймер',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  widget.day.reflectionQuestion,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _reflectionController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Запиши в 1–2 предложениях, что сделал или понял...',
                    filled: true,
                    fillColor: AppColors.bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _finishDayAction,
                    icon: const Icon(Icons.verified_outlined),
                    label: Text(
                      'Завершить День ${widget.day.dayNumber} и создать Артефакт',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeSelectorTile({
    required bool selected,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: selected ? Colors.white : AppColors.textMain,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: selected ? Colors.white70 : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
