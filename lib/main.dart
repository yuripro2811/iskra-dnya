import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const IskraDnyaApp());
}

// ============================================================================
// ПАЛИТРА И ТЕМА
// ============================================================================

class AppColors {
  static const Color bg = Color(0xFFFAF8F5);
  static const Color card = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF2D4F43);
  static const Color primaryDark = Color(0xFF1E372E);
  static const Color accent = Color(0xFFC86D51);
  static const Color gold = Color(0xFFE5A93C);
  static const Color freeze = Color(0xFF4BA3C7);
  static const Color textMain = Color(0xFF1E1E1E);
  static const Color textMuted = Color(0xFF6E6A63);
  static const Color border = Color(0xFFE6E0D6);
}

class IskraDnyaApp extends StatelessWidget {
  const IskraDnyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Искра Дня',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.card,
        ),
        fontFamily: 'Georgia',
      ),
      home: const SplashScreen(),
    );
  }
}

// ============================================================================
// МОДЕЛИ ДАННЫХ (90 ДНЕЙ / 3 МЕСЯЦА)
// ============================================================================

enum SoundscapeType {
  tokyoCity('Шум ночного Токио'),
  nightSkyCrickets('Ночное небо и сверчки'),
  waterfall('Мощный водопад'),
  fjordWind('Ветер северных фьордов'),
  oceanWaves('Океанский прибой'),
  forestBirds('Утренний лес и птицы'),
  cityBells('Утренняя площадь и колокол'),
  tibetanBowl('Горный ветер и поющая чаша');

  final String title;
  const SoundscapeType(this.title);
}

class PhraseItem {
  final String language;
  final String original;
  final String transcription;
  final String translation;
  final String dialogue;

  const PhraseItem({
    required this.language,
    required this.original,
    required this.transcription,
    required this.translation,
    required this.dialogue,
  });
}

class DailyEdition {
  final int dayNumber; // 1..90
  final int monthNumber; // 1..3
  final String chapterTitle;
  final String themeTitle;
  final String locationName;
  final String countryName;
  final String flagEmoji;
  final double mapX; // 0.0 .. 1.0 на карте мира
  final double mapY; // 0.0 .. 1.0 на карте мира
  final SoundscapeType soundscape;
  final String imageUrl;
  final List<Color> fallbackGradient;
  final String quoteText;
  final String quoteAuthor;
  final String personName;
  final String personRole;
  final String storyTitle;
  final List<String> storyParagraphs;
  final String keyTakeaway;
  final PhraseItem phrase;
  final String challengeText;
  final String reflectionQuestion;

  const DailyEdition({
    required this.dayNumber,
    required this.monthNumber,
    required this.chapterTitle,
    required this.themeTitle,
    required this.locationName,
    required this.countryName,
    required this.flagEmoji,
    required this.mapX,
    required this.mapY,
    required this.soundscape,
    required this.imageUrl,
    required this.fallbackGradient,
    required this.quoteText,
    required this.quoteAuthor,
    required this.personName,
    required this.personRole,
    required this.storyTitle,
    required this.storyParagraphs,
    required this.keyTakeaway,
    required this.phrase,
    required this.challengeText,
    required this.reflectionQuestion,
  });
}

class SavedPhraseProgress {
  final int dayNumber;
  final String language;
  final String original;
  final String transcription;
  final String translation;
  final int stage; // 0 = через 1 день, 1 = через 3 дня, 2 = через 7 дней, 3 = выучено
  final int dueAtVirtualDay;

  const SavedPhraseProgress({
    required this.dayNumber,
    required this.language,
    required this.original,
    required this.transcription,
    required this.translation,
    required this.stage,
    required this.dueAtVirtualDay,
  });

  SavedPhraseProgress copyWith({int? stage, int? dueAtVirtualDay}) {
    return SavedPhraseProgress(
      dayNumber: dayNumber,
      language: language,
      original: original,
      transcription: transcription,
      translation: translation,
      stage: stage ?? this.stage,
      dueAtVirtualDay: dueAtVirtualDay ?? this.dueAtVirtualDay,
    );
  }

  Map<String, dynamic> toJson() => {
        'dayNumber': dayNumber,
        'language': language,
        'original': original,
        'transcription': transcription,
        'translation': translation,
        'stage': stage,
        'dueAtVirtualDay': dueAtVirtualDay,
      };

  factory SavedPhraseProgress.fromJson(Map<String, dynamic> json) {
    return SavedPhraseProgress(
      dayNumber: json['dayNumber'] as int,
      language: json['language'] as String,
      original: json['original'] as String,
      transcription: json['transcription'] as String,
      translation: json['translation'] as String,
      stage: json['stage'] as int,
      dueAtVirtualDay: json['dueAtVirtualDay'] as int,
    );
  }
}

class TimeCapsuleItem {
  final String id;
  final String createdAtLabel;
  final int unlockDays;
  final String message;
  final bool opened;

  const TimeCapsuleItem({
    required this.id,
    required this.createdAtLabel,
    required this.unlockDays,
    required this.message,
    required this.opened,
  });

  TimeCapsuleItem copyWith({bool? opened}) => TimeCapsuleItem(
        id: id,
        createdAtLabel: createdAtLabel,
        unlockDays: unlockDays,
        message: message,
        opened: opened ?? this.opened,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAtLabel': createdAtLabel,
        'unlockDays': unlockDays,
        'message': message,
        'opened': opened,
      };

  factory TimeCapsuleItem.fromJson(Map<String, dynamic> json) => TimeCapsuleItem(
        id: json['id'] as String,
        createdAtLabel: json['createdAtLabel'] as String,
        unlockDays: json['unlockDays'] as int,
        message: json['message'] as String,
        opened: json['opened'] as bool,
      );
}

// ============================================================================
// ГЕНЕРАТОР РЕАЛЬНОГО АУДИО (PCM WAV В ПАМЯТИ ДЛЯ КАЖДОЙ ЛОКАЦИИ)
// ============================================================================

class AmbientWavFactory {
  static final Map<SoundscapeType, Uint8List> _cache = {};

  static Uint8List getWavFor(SoundscapeType type) {
    if (_cache.containsKey(type)) return _cache[type]!;
    const int sampleRate = 16000;
    const int durationSeconds = 4;
    const int numSamples = sampleRate * durationSeconds;
    final bytes = ByteData(44 + numSamples * 2);

    // WAV Заголовок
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

    final rng = math.Random(type.index + 42);
    double smoothNoise = 0.0;

    for (int i = 0; i < numSamples; i++) {
      final double t = i / sampleRate;
      final double white = rng.nextDouble() * 2.0 - 1.0;
      double signal = 0.0;

      switch (type) {
        case SoundscapeType.tokyoCity:
          // Низкий гул мегаполиса + мягкий вечерний аккорд
          smoothNoise = smoothNoise * 0.96 + white * 0.04;
          final hum = math.sin(2 * math.pi * 65 * t) * 0.14 +
              math.sin(2 * math.pi * 130.8 * t) * 0.07;
          signal = smoothNoise * 0.55 + hum;
          break;

        case SoundscapeType.nightSkyCrickets:
          // Тихая ночь + ритмичное стрекотание сверчков
          smoothNoise = smoothNoise * 0.98 + white * 0.02;
          final pulse = (math.sin(2 * math.pi * 3.5 * t) > 0.35) ? 1.0 : 0.0;
          final chirp = math.sin(2 * math.pi * 4100 * t) *
              math.sin(2 * math.pi * 28 * t) *
              pulse *
              0.12;
          signal = smoothNoise * 0.25 + chirp;
          break;

        case SoundscapeType.waterfall:
          // Плотный поток воды с мягкой фильтрацией
          smoothNoise = smoothNoise * 0.82 + white * 0.18;
          final rumble = math.sin(2 * math.pi * 55 * t) * 0.1;
          signal = smoothNoise * 0.45 + rumble;
          break;

        case SoundscapeType.fjordWind:
          // Плавно нарастающий и стихающий ветер в горах
          smoothNoise = smoothNoise * 0.93 + white * 0.07;
          final gust = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(2 * math.pi * 0.25 * t));
          final whistle = math.sin(2 * math.pi * (280 + 40 * math.sin(t)) * t) * 0.05;
          signal = (smoothNoise * 0.6 + whistle) * gust;
          break;

        case SoundscapeType.oceanWaves:
          // Медленные накатывающие волны прибоя
          smoothNoise = smoothNoise * 0.89 + white * 0.11;
          final waveEnv = math.pow(0.5 + 0.5 * math.sin(2 * math.pi * 0.25 * t), 2).toDouble();
          signal = smoothNoise * (0.18 + 0.45 * waveEnv);
          break;

        case SoundscapeType.forestBirds:
          // Лёгкий шелест листвы + редкие утренние трели
          smoothNoise = smoothNoise * 0.95 + white * 0.05;
          final birdWindow = (t % 2.0 > 0.3 && t % 2.0 < 0.75) ? 1.0 : 0.0;
          final freq = 2200 + 600 * math.sin(2 * math.pi * 9 * t);
          final bird = math.sin(2 * math.pi * freq * t) * birdWindow * 0.09;
          signal = smoothNoise * 0.3 + bird;
          break;

        case SoundscapeType.cityBells:
          // Атмосфера старинной площади + мягкий обертон колокола
          smoothNoise = smoothNoise * 0.94 + white * 0.06;
          final decay = math.exp(-(t % 4.0) * 1.1);
          final bell = (math.sin(2 * math.pi * 440 * t) * 0.14 +
                  math.sin(2 * math.pi * 880 * t) * 0.06) *
              decay;
          signal = smoothNoise * 0.3 + bell;
          break;

        case SoundscapeType.tibetanBowl:
          // Глубокий резонанс поющей чаши
          final env = 0.65 + 0.35 * math.sin(2 * math.pi * 0.25 * t);
          final bowl = math.sin(2 * math.pi * 174 * t) * 0.18 +
              math.sin(2 * math.pi * 348 * t) * 0.08 +
              math.sin(2 * math.pi * 522 * t) * 0.04;
          signal = bowl * env;
          break;
      }

      // Плавная склейка начала и конца лупа (fade in/out 50 мс)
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
}

// ============================================================================
// БАЗА КОНТЕНТА НА 3 МЕСЯЦА (90 ДНЕЙ)
// ============================================================================

class CurriculumRepository {
  static final List<DailyEdition> _baseEditions = [
    // 1. Норвегия
    const DailyEdition(
      dayNumber: 1,
      monthNumber: 1,
      chapterTitle: 'Глава 1 • Смелость старта',
      themeTitle: 'Подготовка важнее рывка',
      locationName: 'Язык Тролля, Норвегия',
      countryName: 'Норвегия',
      flagEmoji: '🇳🇴',
      mapX: 0.51,
      mapY: 0.21,
      soundscape: SoundscapeType.fjordWind,
      imageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF1F3A4D), Color(0xFF4A707A)],
      quoteText: '«Победа ждёт того, у кого всё приведено в порядок — люди называют это удачей».',
      quoteAuthor: 'Руаль Амундсен',
      personName: 'Руаль Амундсен',
      personRole: 'Полярный исследователь',
      storyTitle: 'Почему система побеждает героизм',
      storyParagraphs: [
        'В 1911 году две экспедиции шли к Южному полюсу. Роберт Скотт делал ставку на силу воли на пределе возможностей, а Руаль Амундсен годами изучал быт народов Севера и рассчитывал каждый километр маршрута.',
        'Команда Амундсена проходила ровно по 25 километров в день и останавливалась на отдых даже в ясную погоду. Они достигли полюса на 34 дня раньше и вернулись без единой потери.',
      ],
      keyTakeaway: 'Большие цели покоряются не надрывом в один день, а спокойным ежедневным ритмом.',
      phrase: PhraseItem(
        language: 'Норвежский',
        original: 'Ut på tur, aldri sur',
        transcription: '[Ут по тур, альдри сур]',
        translation: 'На прогулке никогда не грустишь',
        dialogue: '— На улице прохладно, может останемся дома?\n— Ut på tur, aldri sur! Одевайся и пойдём.',
      ),
      challengeText: 'Запиши самый первый микроскопический шаг для дела, которое давно откладываешь.',
      reflectionQuestion: 'К какому важному шагу ты можешь спокойно подготовиться уже сегодня?',
    ),

    // 2. Япония (Токио)
    const DailyEdition(
      dayNumber: 2,
      monthNumber: 1,
      chapterTitle: 'Глава 1 • Смелость старта',
      themeTitle: 'Искусство маленьких шагов',
      locationName: 'Сибуя, Токио, Япония',
      countryName: 'Япония',
      flagEmoji: '🇯🇵',
      mapX: 0.85,
      mapY: 0.37,
      soundscape: SoundscapeType.tokyoCity,
      imageUrl: 'https://images.unsplash.com/photo-1540959733332-eab4deabeeaf?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF1D243B), Color(0xFF4C3B63)],
      quoteText: '«Если ты твёрдо решил что-то сделать, главное — не спешить и не останавливаться».',
      quoteAuthor: 'Харуки Мураками',
      personName: 'Харуки Мураками',
      personRole: 'Писатель и марафонец',
      storyTitle: 'Полчаса за кухонным столом после работы',
      storyParagraphs: [
        'До 29 лет Харуки Мураками управлял небольшим джаз-баром в Токио и с утра до ночи стоял за стойкой. Когда ему пришла идея романа, свободного времени не было совсем.',
        'Он стал садиться за текст каждый вечер после закрытия бара ровно на 30 минут, а утром выходил на пробежку. За сорок лет такой привычки он написал десятки книг и пробежал более 30 марафонов.',
      ],
      keyTakeaway: 'Тридцать минут каждый день сильнее, чем восемь часов раз в полгода.',
      phrase: PhraseItem(
        language: 'Японский',
        original: '七転び八起き (Nana korobi ya oki)',
        transcription: '[Нана короби я оки]',
        translation: 'Семь раз упади, восемь раз поднимись',
        dialogue: '— Первая попытка вышла неудачной...\n— Помни: Нана короби я оки. Сделай вывод и попробуй ещё раз.',
      ),
      challengeText: 'Удели ровно 10 минут без телефона тому, чему хочешь научиться.',
      reflectionQuestion: 'Какое действие на 15 минут в день изменит твою жизнь через год?',
    ),

    // 3. Исландия (Водопад)
    const DailyEdition(
      dayNumber: 3,
      monthNumber: 1,
      chapterTitle: 'Глава 1 • Смелость старта',
      themeTitle: 'Любопытство сильнее страха',
      locationName: 'Водопад Скоугафосс, Исландия',
      countryName: 'Исландия',
      flagEmoji: '🇮🇸',
      mapX: 0.44,
      mapY: 0.20,
      soundscape: SoundscapeType.waterfall,
      imageUrl: 'https://images.unsplash.com/photo-1476610182048-b716b8518aae?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF1D434E), Color(0xFF5D8A96)],
      quoteText: '«В жизни нет ничего, чего стоило бы бояться, есть только то, что нужно понять».',
      quoteAuthor: 'Мария Склодовская-Кюри',
      personName: 'Мария Склодовская-Кюри',
      personRole: 'Физик и химик, дважды лауреат Нобелевской премии',
      storyTitle: 'Четыре года в неотапливаемом сарае',
      storyParagraphs: [
        'Чтобы выделить чистый радий, Мария и Пьер Кюри четыре года вручную перерабатывали тонны урановой руды в старом деревянном сарае с протекающей крышей.',
        'Вместо жалоб на нехватку оборудования Мария называла те годы самыми счастливыми, потому что каждый день приближал их к разгадке строения материи.',
      ],
      keyTakeaway: 'Когда понимаешь, зачем делаешь работу, внешние неудобства перестают останавливать.',
      phrase: PhraseItem(
        language: 'Исландский',
        original: 'Þetta reddast',
        transcription: '[Тетта реддаст]',
        translation: 'В конце концов всё обязательно наладится',
        dialogue: '— План поменялся в последний момент!\n— Þetta reddast, сейчас спокойно во всём разберёмся.',
      ),
      challengeText: 'Разберись в одном вопросе, который казался слишком сложным, потратив 5 минут на поиск ответа.',
      reflectionQuestion: 'Какой страх исчезнет, если ты просто изучишь тему глубже?',
    ),

    // 4. Чили (Ночное небо)
    const DailyEdition(
      dayNumber: 4,
      monthNumber: 1,
      chapterTitle: 'Глава 1 • Смелость старта',
      themeTitle: 'Тишина для больших идей',
      locationName: 'Пустыня Атакама, Чили',
      countryName: 'Чили',
      flagEmoji: '🇨🇱',
      mapX: 0.30,
      mapY: 0.76,
      soundscape: SoundscapeType.nightSkyCrickets,
      imageUrl: 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF0E1628), Color(0xFF283E63)],
      quoteText: '«Смотрите на звёзды, а не себе под ноги. Будьте любопытны».',
      quoteAuthor: 'Стивен Хокинг',
      personName: 'Стивен Хокинг',
      personRole: 'Физик-теоретик',
      storyTitle: 'Вселенная внутри воображения',
      storyParagraphs: [
        'Когда болезнь лишила Стивена Хокинга возможности писать формулы на бумаге, он научился держать сложнейшие геометрические образы чёрных дыр целиком в уме.',
        'Ограничения заставили его отбросить всё второстепенное и видеть суть уравнений яснее, чем удавалось другим.',
      ],
      keyTakeaway: 'Ясность мысли приходит тогда, когда ты убираешь информационный шум.',
      phrase: PhraseItem(
        language: 'Испанский',
        original: 'Poco a poco se anda lejos',
        transcription: '[Поко а поко се анда лехос]',
        translation: 'Шаг за шагом уйдёшь далеко',
        dialogue: '— До вершины ещё три часа пути.\n— Poco a poco se anda lejos, просто держи свой темп.',
      ),
      challengeText: 'Проведи 15 минут перед сном в полной тишине без экранов.',
      reflectionQuestion: 'О чём ты думаешь, когда вокруг нет ни одного уведомления?',
    ),

    // 5. Италия (Флоренция)
    const DailyEdition(
      dayNumber: 5,
      monthNumber: 1,
      chapterTitle: 'Глава 1 • Смелость старта',
      themeTitle: 'Наблюдательность мастера',
      locationName: 'Флоренция, Тоскана, Италия',
      countryName: 'Италия',
      flagEmoji: '🇮🇹',
      mapX: 0.52,
      mapY: 0.33,
      soundscape: SoundscapeType.cityBells,
      imageUrl: 'https://images.unsplash.com/photo-1543429776-2782fc8e1acd?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF5D3A29), Color(0xFFA66E4E)],
      quoteText: '«Природа так обо всём позаботилась, что повсюду ты находишь, чему учиться».',
      quoteAuthor: 'Леонардо да Винчи',
      personName: 'Леонардо да Винчи',
      personRole: 'Художник, инженер и исследователь',
      storyTitle: 'Записная книжка на поясе',
      storyParagraphs: [
        'Леонардо всю жизнь носил на поясе маленький блокнот и записывал туда всё, что вызывало вопросы: от устройства крыла птицы до движения воды у моста.',
        'Именно привычка фиксировать наблюдения превратила его из обычного ученика мастерской в универсального гения.',
      ],
      keyTakeaway: 'Любая гениальная идея начинается с привычки внимательно смотреть по сторонам.',
      phrase: PhraseItem(
        language: 'Итальянский',
        original: 'Chi va piano, va sano e va lontano',
        transcription: '[Ки ва пьяно, ва сано э ва лонтано]',
        translation: 'Кто идёт спокойно, идёт уверенно и далеко',
        dialogue: '— Боюсь не успеть сделать всё идеально сразу.\n— Chi va piano, va sano e va lontano!',
      ),
      challengeText: 'Запиши в заметки 3 интересных наблюдения, которые заметишь сегодня на улице.',
      reflectionQuestion: 'Что необычного ты заметил за последнюю неделю?',
    ),

    // 6. Новая Зеландия
    const DailyEdition(
      dayNumber: 6,
      monthNumber: 1,
      chapterTitle: 'Глава 1 • Смелость старта',
      themeTitle: 'Терпение исследователя',
      locationName: 'Милфорд-Саунд, Новая Зеландия',
      countryName: 'Новая Зеландия',
      flagEmoji: '🇳🇿',
      mapX: 0.92,
      mapY: 0.81,
      soundscape: SoundscapeType.forestBirds,
      imageUrl: 'https://images.unsplash.com/photo-1507699622108-4be3abd695ad?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF23473B), Color(0xFF4F7D6A)],
      quoteText: '«То, что ты делаешь, имеет значение, и тебе решать, какое именно».',
      quoteAuthor: 'Джейн Гудолл',
      personName: 'Джейн Гудолл',
      personRole: 'Приматолог и защитник природы',
      storyTitle: 'Месяцы молчаливого доверия',
      storyParagraphs: [
        'В 26 лет Джейн Гудолл приехала в заповедник Гомбе без университетского диплома. Первые месяцы шимпанзе убегали, едва завидев её.',
        'Она приходила на один и тот же склон каждый рассвет и просто спокойно сидела, не пытаясь ускорить события. Через полгода животные приняли её и позволили сделать открытия, перевернувшие науку.',
      ],
      keyTakeaway: 'Настоящее доверие и глубокие результаты не терпят суеты.',
      phrase: PhraseItem(
        language: 'Маори',
        original: 'Kia kaha',
        transcription: '[Киа каха]',
        translation: 'Будь сильным и стойким',
        dialogue: '— Завтра важный день.\n— Kia kaha, я в тебя верю!',
      ),
      challengeText: 'Выслушай собеседника сегодня, не перебивая и не проверяя телефон.',
      reflectionQuestion: 'В какой сфере тебе сейчас полезно проявить чуть больше терпения?',
    ),

    // 7. Южная Корея (Чеджу)
    const DailyEdition(
      dayNumber: 7,
      monthNumber: 1,
      chapterTitle: 'Глава 1 • Смелость старта',
      themeTitle: 'Работа над базой',
      locationName: 'Остров Чеджу, Южная Корея',
      countryName: 'Южная Корея',
      flagEmoji: '🇰🇷',
      mapX: 0.82,
      mapY: 0.39,
      soundscape: SoundscapeType.oceanWaves,
      imageUrl: 'https://images.unsplash.com/photo-1538485399081-7191377e8241?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF1D4E5F), Color(0xFF4F8A9B)],
      quoteText: '«Талант открывает дверь, но только ежедневный труд удерживает тебя внутри».',
      quoteAuthor: 'Сон Хын Мин',
      personName: 'Сон Хын Мин',
      personRole: 'Футболист, капитан сборной Южной Кореи',
      storyTitle: 'Шесть лет только базовых упражнений',
      storyParagraphs: [
        'В детстве отец запретил Сон Хын Мину участвовать в матчах и заставлял по 4 часа в день отрабатывать только контроль мяча обеими ногами.',
        'Когда спустя годы Сон вышел на профессиональное поле, он одинаково мощно бил с любой ноги, потому что его фундамент был доведён до автоматизма.',
      ],
      keyTakeaway: 'Безупречное владение простыми основами делает сложные задачи лёгкими.',
      phrase: PhraseItem(
        language: 'Корейский',
        original: '시작이 반이다 (Sijagi banida)',
        transcription: '[Сиджаги панида]',
        translation: 'Хорошее начало — уже половина дела',
        dialogue: '— Никак не могу взяться за проект.\n— Сиджаги панида! Просто открой файл и начни.',
      ),
      challengeText: 'Отточи один базовый навык в своей работе или учёбе в течение 10 минут.',
      reflectionQuestion: 'Какой базовый навык даст тебе максимальный рост, если его подтянуть?',
    ),

    // 8. Непал (Эверест)
    const DailyEdition(
      dayNumber: 8,
      monthNumber: 1,
      chapterTitle: 'Глава 2 • Внутренняя опора',
      themeTitle: 'Вершина внутри тебя',
      locationName: 'Базовый лагерь Эвереста, Непал',
      countryName: 'Непал',
      flagEmoji: '🇳🇵',
      mapX: 0.72,
      mapY: 0.43,
      soundscape: SoundscapeType.tibetanBowl,
      imageUrl: 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF2B3A4A), Color(0xFF6C7F93)],
      quoteText: '«Мы покоряем не гору, а самих себя».',
      quoteAuthor: 'Эдмунд Хиллари',
      personName: 'Эдмунд Хиллари и Тенцинг Норгей',
      personRole: 'Первовосходители на Эверест',
      storyTitle: 'Пчеловод, который поднялся выше всех',
      storyParagraphs: [
        'До восхождения на Джомолунгму в 1953 году новозеландец Эдмунд Хиллари был обычным пчеловодом. После неудачной попытки за два года до этого он не отступился, а тщательно изучил каждую трещину ледопада Кхумбу.',
        'На вершине они с Тенцингом пожали друг другу руки, оставили в снегу сладости и через 15 минут начали спокойный спуск — ведь альпинизм заканчивается только внизу.',
      ],
      keyTakeaway: 'Успех измеряется не только моментом триумфа, но и тем, как спокойно ты идёшь дальше.',
      phrase: PhraseItem(
        language: 'Непальский',
        original: 'बिस्तारै जानुहोस् (Bistārai jānuhos)',
        transcription: '[Бистарай джанухос]',
        translation: 'Иди медленно и осознанно',
        dialogue: '— В горах легко сбить дыхание.\n— Бистарай джанухос — береги силы на всю дистанцию.',
      ),
      challengeText: 'Сделай 5 глубоких спокойных вдохов и выдохов, расправив плечи.',
      reflectionQuestion: 'Какую свою «вершину» ты уже покорил за прошлый год?',
    ),

    // 9. Перу
    const DailyEdition(
      dayNumber: 9,
      monthNumber: 1,
      chapterTitle: 'Глава 2 • Внутренняя опора',
      themeTitle: 'Вера после отказов',
      locationName: 'Мачу-Пикчу, Перу',
      countryName: 'Перу',
      flagEmoji: '🇵🇪',
      mapX: 0.28,
      mapY: 0.63,
      soundscape: SoundscapeType.fjordWind,
      imageUrl: 'https://images.unsplash.com/photo-1526392060635-9d6019884377?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF2C4A3E), Color(0xFF6B8E78)],
      quoteText: '«Все наши мечты могут сбыться, если у нас хватит смелости идти за ними».',
      quoteAuthor: 'Уолт Дисней',
      personName: 'Уолт Дисней',
      personRole: 'Художник-мультипликатор и продюсер',
      storyTitle: 'Уволен за «отсутствие воображения»',
      storyParagraphs: [
        'В молодости Уолта Диснея уволили из редакции газеты со словами, что ему не хватает оригинальных идей. Его первая анимационная студия обанкротилась, а права на первого успешного персонажа забрали партнёры.',
        'Возвращаясь в поезде после провала переговоров, он набросал на листе бумаги мышонка, который через несколько лет стал символом мировой анимации.',
      ],
      keyTakeaway: 'Чужая оценка твоих способностей — это всего лишь мнение, а не приговор.',
      phrase: PhraseItem(
        language: 'Кечуа',
        original: 'Allinllachu',
        transcription: '[Альинльячу]',
        translation: 'Всё ли у тебя хорошо? (С пожеланием мира)',
        dialogue: '— Allinllachu, друг!\n— Всё отлично, спасибо, что спросил.',
      ),
      challengeText: 'Вспомни одну прошлую неудачу и запиши, чему полезному она тебя научила.',
      reflectionQuestion: 'Какой отказ в прошлом на самом деле открыл тебе лучшую дорогу?',
    ),

    // 10. Швейцария
    const DailyEdition(
      dayNumber: 10,
      monthNumber: 1,
      chapterTitle: 'Глава 2 • Внутренняя опора',
      themeTitle: 'Простота сложных вещей',
      locationName: 'Церматт и Маттерхорн, Швейцария',
      countryName: 'Швейцария',
      flagEmoji: '🇨🇭',
      mapX: 0.50,
      mapY: 0.30,
      soundscape: SoundscapeType.waterfall,
      imageUrl: 'https://images.unsplash.com/photo-1530122037265-a5f1f91d3b99?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF243B55), Color(0xFF537895)],
      quoteText: '«Среди беспорядка найдите простоту; среди раздора — гармонию».',
      quoteAuthor: 'Альберт Эйнштейн',
      personName: 'Альберт Эйнштейн',
      personRole: 'Физик-теоретик',
      storyTitle: 'Мысленные эксперименты в патентном бюро',
      storyParagraphs: [
        'Работая скромным экспертом в патентном бюро Берна, Эйнштейн быстро разбирался с заявками, а в оставшееся время задавал себе наивные детские вопросы: «Что я увижу, если погонюсь за лучом света?»',
        'Из этих мысленных картинок родилась теория относительности, изменившая современную физику.',
      ],
      keyTakeaway: 'Не бойся задавать простые вопросы — в них часто скрываются главные ответы.',
      phrase: PhraseItem(
        language: 'Немецкий',
        original: 'In der Ruhe liegt die Kraft',
        transcription: '[Ин дер Руэ лигт ди Крафт]',
        translation: 'В спокойствии заключается сила',
        dialogue: '— Слишком много задач навалилось сразу.\n— In der Ruhe liegt die Kraft. Разбери их по одной.',
      ),
      challengeText: 'Убери лишние предметы со своего рабочего стола прямо сейчас.',
      reflectionQuestion: 'Что в твоей жизни можно упростить уже на этой неделе?',
    ),

    // 11. Греция
    const DailyEdition(
      dayNumber: 11,
      monthNumber: 2,
      chapterTitle: 'Глава 5 • Ясность мышления',
      themeTitle: 'Власть над реакцией',
      locationName: 'Санторини, Греция',
      countryName: 'Греция',
      flagEmoji: '🇬🇷',
      mapX: 0.55,
      mapY: 0.36,
      soundscape: SoundscapeType.oceanWaves,
      imageUrl: 'https://images.unsplash.com/photo-1570077188670-e3a8d69ac5ff?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF1B4F72), Color(0xFF5DADE2)],
      quoteText: '«Ты имеешь власть над своим разумом, а не над внешними событиями. Осознай это — и обретёшь силу».',
      quoteAuthor: 'Марк Аврелий',
      personName: 'Марк Аврелий',
      personRole: 'Римский император и философ-стоик',
      storyTitle: 'Дневник «Наедине с собой» в походном шатре',
      storyParagraphs: [
        'Имея абсолютную власть над империей, Марк Аврелий каждый вечер в военном лагере писал заметки исключительно для самого себя — напоминания о том, как оставаться честным, сдержанным и справедливым.',
        'Он не планировал издавать эти записи, но спустя две тысячи лет они остаются лучшим руководством по самообладанию.',
      ],
      keyTakeaway: 'Мы не всегда выбираем обстоятельства, но всегда выбираем свой ответ на них.',
      phrase: PhraseItem(
        language: 'Греческий',
        original: 'Γνῶθι σεαυτόν (Gnothi seauton)',
        transcription: '[Гноти сеавтон]',
        translation: 'Познай самого себя',
        dialogue: '— Не понимаю, чего хочу дальше.\n— Начни с главного принципа: Гноти сеавтон.',
      ),
      challengeText: 'В любой раздражающей ситуации сегодня сделай паузу в 3 секунды перед ответом.',
      reflectionQuestion: 'На что ты тратишь нервы, хотя не можешь на это повлиять?',
    ),

    // 12. Франция
    const DailyEdition(
      dayNumber: 12,
      monthNumber: 2,
      chapterTitle: 'Глава 5 • Ясность мышления',
      themeTitle: 'Смелость менять мир',
      locationName: 'Мон-Сен-Мишель, Франция',
      countryName: 'Франция',
      flagEmoji: '🇫🇷',
      mapX: 0.47,
      mapY: 0.29,
      soundscape: SoundscapeType.cityBells,
      imageUrl: 'https://images.unsplash.com/photo-1502602898657-3e91760cbb34?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF34495E), Color(0xFF7F8C8D)],
      quoteText: '«Удача благоприятствует только подготовленному уму».',
      quoteAuthor: 'Луи Пастер',
      personName: 'Луи Пастер',
      personRole: 'Микробиолог и химик',
      storyTitle: 'Открытие из забытой чашки в лаборатории',
      storyParagraphs: [
        'Уезжая в отпуск, ассистент Пастера забыл убрать культуру бактерий. Вернувшись, учёные обнаружили, что ослабленные микробы не погубили подопытных птиц, а выработали у них иммунитет.',
        'Случайность заметил только тот, кто годами искал способ победить инфекции.',
      ],
      keyTakeaway: 'Счастливые случайности происходят с теми, кто продолжает экспериментировать.',
      phrase: PhraseItem(
        language: 'Французский',
        original: 'Petit à petit, l’oiseau fait son nid',
        transcription: '[Пёти а пёти, луазо фэ сон ни]',
        translation: 'Понемногу птица вьёт своё гнездо',
        dialogue: '— Дом строится медленнее, чем хотелось.\n— Petit à petit, l’oiseau fait son nid!',
      ),
      challengeText: 'Сделай один небольшой эксперимент в привычной задаче, попробовав новый способ.',
      reflectionQuestion: 'Какую идею ты давно хочешь протестировать на практике?',
    ),

    // 13. Канада
    const DailyEdition(
      dayNumber: 13,
      monthNumber: 2,
      chapterTitle: 'Глава 6 • Глубина и выносливость',
      themeTitle: 'Движение вперёд',
      locationName: 'Озеро Морейн, Банф, Канада',
      countryName: 'Канада',
      flagEmoji: '🇨🇦',
      mapX: 0.20,
      mapY: 0.26,
      soundscape: SoundscapeType.forestBirds,
      imageUrl: 'https://images.unsplash.com/photo-1503614472-8c93d56e92ce?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF154360), Color(0xFF48C9B0)],
      quoteText: '«Даже если бы мне оставалось жить один день, я бы всё равно вышел на пробежку».',
      quoteAuthor: 'Терри Фокс',
      personName: 'Терри Фокс',
      personRole: 'Атлет и символ мужества',
      storyTitle: 'Марафон надежды через всю страну',
      storyParagraphs: [
        'Потеряв ногу из-за болезни, 21-летний канадец Терри Фокс решил пробежать через всю Канаду от океана до океана, чтобы собрать средства на исследования медицины.',
        'Он пробегал по 42 километра каждый день в любую погоду на протезе и преодолел 5 373 километра, вдохновив миллионы людей по всему миру.',
      ],
      keyTakeaway: 'Когда цель больше личного комфорта, находятся силы, о которых ты не подозревал.',
      phrase: PhraseItem(
        language: 'Английский',
        original: 'One step at a time',
        transcription: '[Уан степ эт э тайм]',
        translation: 'По одному шагу за раз',
        dialogue: '— Дистанция кажется огромной.\n— Just take it one step at a time.',
      ),
      challengeText: 'Пройди пешком хотя бы одну лишнюю остановку на свежем воздухе.',
      reflectionQuestion: 'Ради чего большего ты готов проявлять настойчивость?',
    ),

    // 14. Марокко
    const DailyEdition(
      dayNumber: 14,
      monthNumber: 2,
      chapterTitle: 'Глава 6 • Глубина и выносливость',
      themeTitle: 'Дорога учит лучше книг',
      locationName: 'Пустыня Сахара, Мерзуга, Марокко',
      countryName: 'Марокко',
      flagEmoji: '🇲🇦',
      mapX: 0.46,
      mapY: 0.39,
      soundscape: SoundscapeType.nightSkyCrickets,
      imageUrl: 'https://images.unsplash.com/photo-1509316785289-025f5b846b35?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF7E5109), Color(0xFFD68910)],
      quoteText: '«Путешествие сначала лишает тебя дара речи, а потом превращает в лучшего рассказчика».',
      quoteAuthor: 'Ибн Баттута',
      personName: 'Ибн Баттута',
      personRole: 'Великий путешественник XIV века',
      storyTitle: '120 тысяч километров за 29 лет',
      storyParagraphs: [
        'Выехав из родного Танжера в 21 год, Ибн Баттута планировал совершить паломничество и вернуться через пару лет, но любопытство повело его через Африку, Ближний Восток, Индию и Китай.',
        'Он трижды превосходил маршрут Марко Поло по расстоянию и оставил бесценные хроники культур того времени.',
      ],
      keyTakeaway: 'Выход за пределы привычного маршрута расширяет горизонт мышления на всю жизнь.',
      phrase: PhraseItem(
        language: 'Арабский',
        original: 'الصبر مفتاح الفرج (As-sabr miftah al-faraj)',
        transcription: '[Ас-сабр мифтах аль-фарадж]',
        translation: 'Терпение — ключ к облегчению и радости',
        dialogue: '— Ожидание затянулось.\n— Помни: Ас-сабр мифтах аль-фарадж.',
      ),
      challengeText: 'Вернись домой сегодня новой улицей, по которой ещё не ходил.',
      reflectionQuestion: 'Какое место на планете ты мечтаешь увидеть своими глазами?',
    ),

    // 15. Танзания
    const DailyEdition(
      dayNumber: 15,
      monthNumber: 3,
      chapterTitle: 'Глава 9 • Мастерство и свобода',
      themeTitle: 'Объединяющая сила',
      locationName: 'Килиманджаро, Танзания',
      countryName: 'Танзания',
      flagEmoji: '🇹🇿',
      mapX: 0.58,
      mapY: 0.56,
      soundscape: SoundscapeType.forestBirds,
      imageUrl: 'https://images.unsplash.com/photo-1516426122078-c23e76319801?auto=format&fit=crop&w=900&q=80',
      fallbackGradient: [Color(0xFF3E4E2C), Color(0xFF829E5E)],
      quoteText: '«Всё кажется невозможным, пока это не сделано».',
      quoteAuthor: 'Нельсон Мандела',
      personName: 'Нельсон Мандела',
      personRole: 'Правозащитник и государственный деятель',
      storyTitle: '27 лет внутренней свободы',
      storyParagraphs: [
        'Проведя 27 лет в заключении на острове Роббен, Нельсон Мандела не позволил обиде разрушить себя. Выйдя на свободу, он выбрал путь примирения вместо мести и объединил страну.',
        'Любимое стихотворение, которое поддерживало его в самые тёмные дни, заканчивалось словами: «Я — властелин своей судьбы, я — капитан своей души».',
      ],
      keyTakeaway: 'Никто не может отнять у человека право выбирать собственное достоинство.',
      phrase: PhraseItem(
        language: 'Суахили',
        original: 'Haraka haraka haina baraka',
        transcription: '[Харака харака хаина барака]',
        translation: 'В спешке нет благословения (тише едешь — дальше будешь)',
        dialogue: '— Давай сделаем всё за пять минут!\n— Haraka haraka haina baraka, сделаем качественно.',
      ),
      challengeText: 'Поблагодари сегодня человека, чей труд обычно остаётся незамеченным.',
      reflectionQuestion: 'Какое твоё решение делает мир вокруг чуточку спокойнее?',
    ),
  ];

  /// Возвращает полный структурированный маршрут на 90 дней (3 месяца),
  /// обогащая базовые 15 историй уникальными дневными миссиями, цитатами и этапами.
  static List<DailyEdition> getFull90Days() {
    final List<DailyEdition> all = [];

    const List<String> monthChapters = [
      'Глава 1 • Смелость старта',
      'Глава 2 • Внутренняя опора',
      'Глава 3 • Ритм без надрыва',
      'Глава 4 • Итоги 1-го месяца',
      'Глава 5 • Ясность мышления',
      'Глава 6 • Глубина и выносливость',
      'Глава 7 • Искусство фокуса',
      'Глава 8 • Итоги 2-го месяца',
      'Глава 9 • Мастерство и свобода',
      'Глава 10 • Свой почерк',
      'Глава 11 • Горизонт возможностей',
      'Глава 12 • Финал 3-го месяца',
    ];

    const List<String> extraChallenges = [
      'Выдели 5 минут утром, чтобы записать 3 главные задачи дня без второстепенного шума.',
      'Сделай комплимент коллеге или другу за конкретную деталь, которую ты в нём ценишь.',
      'Выпей стакан чистой воды и сделай лёгкую растяжку спины и шеи прямо сейчас.',
      'Удали 10 ненужных скриншотов или файлов, освободив пространство вокруг.',
      'Прочитай 5 страниц книги в спокойном темпе, не отвлекаясь на мессенджеры.',
      'Напиши короткое тёплое сообщение человеку, с которым давно не общался.',
      'Посмотри на небо или горизонт 2 минуты, дав глазам отдохнуть от экрана.',
    ];

    for (int day = 1; day <= 90; day++) {
      final base = _baseEditions[(day - 1) % _baseEditions.length];
      final int month = ((day - 1) ~/ 30) + 1;
      final int chapterIndex = ((day - 1) ~/ 8).clamp(0, monthChapters.length - 1);
      final int cyclePass = (day - 1) ~/ _baseEditions.length;

      final String suffix = cyclePass == 0
          ? ''
          : cyclePass == 1
              ? ' • Уровень 2'
              : ' • Уровень 3';

      all.add(
        DailyEdition(
          dayNumber: day,
          monthNumber: month,
          chapterTitle: monthChapters[chapterIndex],
          themeTitle: '${base.themeTitle}$suffix',
          locationName: base.locationName,
          countryName: base.countryName,
          flagEmoji: base.flagEmoji,
          mapX: (base.mapX + cyclePass * 0.012).clamp(0.06, 0.94),
          mapY: (base.mapY + cyclePass * 0.012).clamp(0.12, 0.88),
          soundscape: base.soundscape,
          imageUrl: base.imageUrl,
          fallbackGradient: base.fallbackGradient,
          quoteText: base.quoteText,
          quoteAuthor: base.quoteAuthor,
          personName: base.personName,
          personRole: base.personRole,
          storyTitle: base.storyTitle,
          storyParagraphs: base.storyParagraphs,
          keyTakeaway: base.keyTakeaway,
          phrase: base.phrase,
          challengeText: cyclePass == 0
              ? base.challengeText
              : extraChallenges[(day + cyclePass) % extraChallenges.length],
          reflectionQuestion: base.reflectionQuestion,
        ),
      );
    }

    return all;
  }
}

// ============================================================================
// ЭКРАН ЗАГРУЗКИ В СТИЛЕ DUOLINGO С МАСКОТОМ «КОМПАС-ИСКРА»
// ============================================================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _progress = 0.0;
  Timer? _timer;

  final List<String> _loadingHints = const [
    'Прокладываем маршрут на 90 дней...',
    'Настраиваем звуки океана, гор и ночного Токио...',
    'Собираем истории людей, изменивших мир...',
    'Готовим твой паспорт путешественника...',
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _timer = Timer.periodic(const Duration(milliseconds: 35), (timer) {
      if (!mounted) return;
      setState(() {
        _progress += 0.024;
        if (_progress >= 1.0) {
          _progress = 1.0;
          timer.cancel();
          Future.delayed(const Duration(milliseconds: 220), () {
            if (!mounted) return;
            Navigator.of(context).pushReplacement(
              PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 450),
                pageBuilder: (_, __, ___) => const MainShellScreen(),
                transitionsBuilder: (_, anim, __, child) =>
                    FadeTransition(opacity: anim, child: child),
              ),
            );
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int hintIndex =
        (_progress * (_loadingHints.length - 1)).floor().clamp(0, _loadingHints.length - 1);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Прыгающий маскот «Компас-Искра»
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final double bounce = -12 * math.sin(_controller.value * math.pi);
                  return Transform.translate(
                    offset: Offset(0, bounce),
                    child: child,
                  );
                },
                child: const _CompassMascot(size: 126),
              ),
              const SizedBox(height: 28),
              const Text(
                'Искра Дня',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '90 дней историй, стран и вдохновения',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 15,
                  color: AppColors.textMuted,
                ),
              ),
              const Spacer(),
              // Фирменная 3D-шкала загрузки
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 16,
                  child: Stack(
                    children: [
                      Container(color: const Color(0xFFE5DFD5)),
                      FractionallySizedBox(
                        widthFactor: _progress,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _loadingHints[hintIndex],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 44),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompassMascot extends StatelessWidget {
  final double size;
  const _CompassMascot({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            color: AppColors.primaryDark,
            offset: Offset(0, 7),
            blurRadius: 0,
          ),
        ],
        border: Border.all(color: Colors.white, width: 4),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Внутренний циферблат
          Container(
            width: size * 0.74,
            height: size * 0.74,
            decoration: BoxDecoration(
              color: const Color(0xFF3A6354),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 1.5),
            ),
          ),
          // Дружелюбные глазки и улыбка
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _eye(),
                  SizedBox(width: size * 0.16),
                  _eye(),
                ],
              ),
              SizedBox(height: size * 0.07),
              Container(
                width: size * 0.18,
                height: size * 0.09,
                decoration: const BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(20),
                  ),
                ),
              ),
            ],
          ),
          // Стрелка-искра сверху
          Positioned(
            top: size * 0.07,
            child: const Icon(
              Icons.explore_rounded,
              color: AppColors.gold,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _eye() {
    return Container(
      width: size * 0.13,
      height: size * 0.15,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * 0.065,
        height: size * 0.075,
        decoration: const BoxDecoration(
          color: AppColors.textMain,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ============================================================================
// ГЛАВНЫЙ КОНТЕЙНЕР ПРИЛОЖЕНИЯ (3 ВКЛАДКИ + СОСТОЯНИЕ)
// ============================================================================

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late final List<DailyEdition> _editions;
  final AudioPlayer _audioPlayer = AudioPlayer();

  int _currentTab = 0;
  int _selectedMonth = 1; // 1..3
  bool _isPlayingAmbient = false;
  SoundscapeType? _activeSoundType;

  // Прогресс пользователя
  String _userName = 'Путешественник';
  String _userAvatar = '🧭';
  int _streakDays = 5;
  int _freezeCount = 2;
  int _xp = 140;
  int _virtualReviewDay = 1;
  int _duoStreakDays = 4;
  bool _duoSparkSent = false;

  Set<int> _completedDays = {1, 2, 3, 4};
  List<SavedPhraseProgress> _savedPhrases = [];
  Map<int, String> _reflections = {};
  List<TimeCapsuleItem> _capsules = [];

  @override
  void initState() {
    super.initState();
    _editions = CurriculumRepository.getFull90Days();
    _loadState();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userName = prefs.getString('userName') ?? 'Путешественник';
      _userAvatar = prefs.getString('userAvatar') ?? '🧭';
      _streakDays = prefs.getInt('streakDays') ?? 5;
      _freezeCount = prefs.getInt('freezeCount') ?? 2;
      _xp = prefs.getInt('xp') ?? 140;
      _virtualReviewDay = prefs.getInt('virtualReviewDay') ?? 1;
      _duoStreakDays = prefs.getInt('duoStreakDays') ?? 4;

      final completedRaw = prefs.getStringList('completedDays');
      if (completedRaw != null) {
        _completedDays = completedRaw.map(int.parse).toSet();
      }

      final phrasesRaw = prefs.getString('savedPhrases');
      if (phrasesRaw != null) {
        final decoded = jsonDecode(phrasesRaw) as List<dynamic>;
        _savedPhrases = decoded
            .map((e) => SavedPhraseProgress.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        // Стартовая фраза для демонстрации интервалов 1 -> 3 -> 7 дней
        final first = _editions.first;
        _savedPhrases = [
          SavedPhraseProgress(
            dayNumber: first.dayNumber,
            language: first.phrase.language,
            original: first.phrase.original,
            transcription: first.phrase.transcription,
            translation: first.phrase.translation,
            stage: 0,
            dueAtVirtualDay: 1,
          ),
        ];
      }

      final reflectionsRaw = prefs.getString('reflections');
      if (reflectionsRaw != null) {
        final decoded = jsonDecode(reflectionsRaw) as Map<String, dynamic>;
        _reflections = decoded.map((k, v) => MapEntry(int.parse(k), v.toString()));
      }

      final capsulesRaw = prefs.getString('capsules');
      if (capsulesRaw != null) {
        final decoded = jsonDecode(capsulesRaw) as List<dynamic>;
        _capsules = decoded
            .map((e) => TimeCapsuleItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    });
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', _userName);
    await prefs.setString('userAvatar', _userAvatar);
    await prefs.setInt('streakDays', _streakDays);
    await prefs.setInt('freezeCount', _freezeCount);
    await prefs.setInt('xp', _xp);
    await prefs.setInt('virtualReviewDay', _virtualReviewDay);
    await prefs.setInt('duoStreakDays', _duoStreakDays);
    await prefs.setStringList(
      'completedDays',
      _completedDays.map((e) => e.toString()).toList(),
    );
    await prefs.setString(
      'savedPhrases',
      jsonEncode(_savedPhrases.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      'reflections',
      jsonEncode(_reflections.map((k, v) => MapEntry(k.toString(), v))),
    );
    await prefs.setString(
      'capsules',
      jsonEncode(_capsules.map((e) => e.toJson()).toList()),
    );
  }

  int get _currentActiveDay {
    for (int d = 1; d <= 90; d++) {
      if (!_completedDays.contains(d)) return d;
    }
    return 90;
  }

  Future<void> _toggleAmbientSound(SoundscapeType type) async {
    HapticFeedback.lightImpact();
    try {
      if (_isPlayingAmbient && _activeSoundType == type) {
        await _audioPlayer.stop();
        setState(() {
          _isPlayingAmbient = false;
        });
      } else {
        final wavBytes = AmbientWavFactory.getWavFor(type);
        await _audioPlayer.stop();
        await _audioPlayer.setReleaseMode(ReleaseMode.loop);
        await _audioPlayer.play(BytesSource(wavBytes));
        setState(() {
          _isPlayingAmbient = true;
          _activeSoundType = type;
        });
      }
    } catch (_) {
      // На случай запуска в среде без аудиодрайвера переключаем визуальный индикатор
      setState(() {
        if (_isPlayingAmbient && _activeSoundType == type) {
          _isPlayingAmbient = false;
        } else {
          _isPlayingAmbient = true;
          _activeSoundType = type;
        }
      });
    }
  }

  Future<void> _stopAmbientSound() async {
    if (!_isPlayingAmbient) return;
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    if (mounted) {
      setState(() => _isPlayingAmbient = false);
    }
  }

  void _openDayStories(DailyEdition edition) {
    HapticFeedback.selectionClick();
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => DayStoriesModalScreen(
              edition: edition,
              isCompleted: _completedDays.contains(edition.dayNumber),
              isPhraseSaved: _savedPhrases.any((p) => p.original == edition.phrase.original),
              initialReflection: _reflections[edition.dayNumber] ?? '',
              isPlayingAmbient:
                  _isPlayingAmbient && _activeSoundType == edition.soundscape,
              onToggleAmbient: () => _toggleAmbientSound(edition.soundscape),
              onSavePhrase: () {
                setState(() {
                  final idx = _savedPhrases
                      .indexWhere((p) => p.original == edition.phrase.original);
                  if (idx >= 0) {
                    _savedPhrases.removeAt(idx);
                  } else {
                    _savedPhrases.add(
                      SavedPhraseProgress(
                        dayNumber: edition.dayNumber,
                        language: edition.phrase.language,
                        original: edition.phrase.original,
                        transcription: edition.phrase.transcription,
                        translation: edition.phrase.translation,
                        stage: 0,
                        dueAtVirtualDay: _virtualReviewDay + 1,
                      ),
                    );
                    _xp += 10;
                  }
                });
                _saveState();
              },
              onCompleteDay: () {
                if (!_completedDays.contains(edition.dayNumber)) {
                  setState(() {
                    _completedDays.add(edition.dayNumber);
                    _streakDays += 1;
                    _xp += 25;
                  });
                  _saveState();
                }
              },
              onUpdateReflection: (text) {
                _reflections[edition.dayNumber] = text;
                _saveState();
              },
            ),
          ),
        )
        .then((_) => _stopAmbientSound());
  }

  void _simulateMissedDay() {
    HapticFeedback.mediumImpact();
    setState(() {
      if (_freezeCount > 0) {
        _freezeCount -= 1;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '❄️ Сработала заморозка! Серия $_streakDays дн. спасена (осталось заморозок: $_freezeCount).',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        _streakDays = 0;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Заморозок не осталось — серия обнулилась. Начни заново сегодня!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
    _saveState();
  }

  void _buyFreeze() {
    if (_xp < 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Нужно 50 XP для покупки заморозки серии.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      _xp -= 50;
      _freezeCount += 1;
    });
    _saveState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ВЕРХНЯЯ ПАНЕЛЬ СТАТУСА (В СТИЛЕ DUOLINGO)
            _buildTopStatusBar(),
            // ОСНОВНАЯ ОБЛАСТЬ ВКЛАДОК
            Expanded(
              child: IndexedStack(
                index: _currentTab,
                children: [
                  _RoutePathTab(
                    editions: _editions,
                    selectedMonth: _selectedMonth,
                    completedDays: _completedDays,
                    activeDay: _currentActiveDay,
                    onSelectMonth: (m) => setState(() => _selectedMonth = m),
                    onTapDay: _openDayStories,
                  ),
                  _PassportTab(
                    editions: _editions,
                    completedDays: _completedDays,
                    savedPhrases: _savedPhrases,
                    virtualReviewDay: _virtualReviewDay,
                    onOpenDay: _openDayStories,
                    onAdvanceReviewDay: () {
                      HapticFeedback.selectionClick();
                      setState(() => _virtualReviewDay += 1);
                      _saveState();
                    },
                    onReviewPhrase: (phrase) {
                      HapticFeedback.lightImpact();
                      setState(() {
                        final idx = _savedPhrases
                            .indexWhere((p) => p.original == phrase.original);
                        if (idx >= 0) {
                          final nextStage = (phrase.stage + 1).clamp(0, 3);
                          final int interval = nextStage == 1
                              ? 3
                              : nextStage == 2
                                  ? 7
                                  : 30;
                          _savedPhrases[idx] = phrase.copyWith(
                            stage: nextStage,
                            dueAtVirtualDay: _virtualReviewDay + interval,
                          );
                          _xp += 10;
                        }
                      });
                      _saveState();
                    },
                  ),
                  _ProfileTab(
                    userName: _userName,
                    userAvatar: _userAvatar,
                    streakDays: _streakDays,
                    freezeCount: _freezeCount,
                    xp: _xp,
                    completedCount: _completedDays.length,
                    duoStreakDays: _duoStreakDays,
                    duoSparkSent: _duoSparkSent,
                    reflections: _reflections,
                    editions: _editions,
                    capsules: _capsules,
                    onUpdateProfile: (name, avatar) {
                      setState(() {
                        _userName = name;
                        _userAvatar = avatar;
                      });
                      _saveState();
                    },
                    onSimulateMissedDay: _simulateMissedDay,
                    onBuyFreeze: _buyFreeze,
                    onSendDuoSpark: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _duoSparkSent = true;
                        _duoStreakDays += 1;
                      });
                      _saveState();
                    },
                    onAddCapsule: (days, text) {
                      setState(() {
                        _capsules.insert(
                          0,
                          TimeCapsuleItem(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            createdAtLabel: 'Сегодня',
                            unlockDays: days,
                            message: text,
                            opened: false,
                          ),
                        );
                      });
                      _saveState();
                    },
                    onOpenCapsule: (id) {
                      setState(() {
                        final idx = _capsules.indexWhere((c) => c.id == id);
                        if (idx >= 0) {
                          _capsules[idx] = _capsules[idx].copyWith(opened: true);
                        }
                      });
                      _saveState();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE9F0ED),
          selectedIndex: _currentTab,
          onDestinationSelected: (idx) {
            HapticFeedback.selectionClick();
            setState(() => _currentTab = idx);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.route_outlined),
              selectedIcon: Icon(Icons.route_rounded, color: AppColors.primary),
              label: 'Маршрут',
            ),
            NavigationDestination(
              icon: Icon(Icons.public_outlined),
              selectedIcon: Icon(Icons.public_rounded, color: AppColors.primary),
              label: 'Паспорт',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              label: 'Профиль',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopStatusBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          // Бейдж прогресса 90 дней
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Text('🧭', style: TextStyle(fontSize: 15)),
                const SizedBox(width: 6),
                Text(
                  '${_completedDays.length}/90 дн.',
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Серия (огонёк)
          _statusPill('🔥', '$_streakDays', const Color(0xFFD96B27)),
          const SizedBox(width: 8),
          // Заморозка серии
          _statusPill('❄️', '$_freezeCount', AppColors.freeze),
          const SizedBox(width: 8),
          // Опыт XP
          _statusPill('✨', '$_xp', AppColors.primary),
        ],
      ),
    );
  }

  Widget _statusPill(String icon, String value, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ВКЛАДКА 1: МАРШРУТ НА 3 МЕСЯЦА (90 ДНЕЙ В СТИЛЕ DUOLINGO)
// ============================================================================

class _RoutePathTab extends StatefulWidget {
  final List<DailyEdition> editions;
  final int selectedMonth;
  final Set<int> completedDays;
  final int activeDay;
  final ValueChanged<int> onSelectMonth;
  final ValueChanged<DailyEdition> onTapDay;

  const _RoutePathTab({
    required this.editions,
    required this.selectedMonth,
    required this.completedDays,
    required this.activeDay,
    required this.onSelectMonth,
    required this.onTapDay,
  });

  @override
  State<_RoutePathTab> createState() => _RoutePathTabState();
}

class _RoutePathTabState extends State<_RoutePathTab> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _jumpToActiveDay() {
    HapticFeedback.selectionClick();
    final int targetMonth = ((widget.activeDay - 1) ~/ 30) + 1;
    if (widget.selectedMonth != targetMonth) {
      widget.onSelectMonth(targetMonth);
    }
    final int indexInMonth = (widget.activeDay - 1) % 30;
    final double offset = (indexInMonth * 108.0).clamp(
      0.0,
      _scrollController.hasClients ? _scrollController.position.maxScrollExtent : 2500.0,
    );
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthEditions = widget.editions
        .where((e) => e.monthNumber == widget.selectedMonth)
        .toList();

    const List<String> monthSubtitles = [
      'Месяц 1 • Смелость и фундамент',
      'Месяц 2 • Дисциплина и ясность',
      'Месяц 3 • Мастерство и свобода',
    ];

    return Stack(
      children: [
        Column(
          children: [
            // Переключатель 3 месяцев
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: List.generate(3, (i) {
                  final int m = i + 1;
                  final bool selected = widget.selectedMonth == m;
                  final int startDay = i * 30 + 1;
                  final int endDay = m * 30;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onSelectMonth(m);
                        if (_scrollController.hasClients) {
                          _scrollController.jumpTo(0);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? AppColors.primary : AppColors.border,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Месяц $m',
                              style: TextStyle(
                                fontFamily: 'sans-serif',
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: selected ? Colors.white : AppColors.textMain,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Дни $startDay–$endDay',
                              style: TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 11,
                                color: selected ? Colors.white70 : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // S-образная лента дней
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: monthEditions.length,
                itemBuilder: (context, index) {
                  final edition = monthEditions[index];
                  final bool showChapterBanner =
                      index == 0 || monthEditions[index - 1].chapterTitle != edition.chapterTitle;

                  final bool isDone = widget.completedDays.contains(edition.dayNumber);
                  final bool isCurrent = edition.dayNumber == widget.activeDay;

                  // Волнообразное смещение узлов влево-вправо
                  final double sway = math.sin(index * 0.85) * 76.0;

                  return Column(
                    children: [
                      if (showChapterBanner)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 10, bottom: 20),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.primaryDark,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                monthSubtitles[widget.selectedMonth - 1].toUpperCase(),
                                style: const TextStyle(
                                  fontFamily: 'sans-serif',
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                edition.chapterTitle,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Transform.translate(
                          offset: Offset(sway, 0),
                          child: _PathNodeWidget(
                            edition: edition,
                            isDone: isDone,
                            isCurrent: isCurrent,
                            onTap: () => widget.onTapDay(edition),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),

        // Кнопка быстрого перехода к активному дню
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            onPressed: _jumpToActiveDay,
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.my_location_rounded, size: 18),
            label: Text(
              'К дню №${widget.activeDay}',
              style: const TextStyle(
                fontFamily: 'sans-serif',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PathNodeWidget extends StatelessWidget {
  final DailyEdition edition;
  final bool isDone;
  final bool isCurrent;
  final VoidCallback onTap;

  const _PathNodeWidget({
    required this.edition,
    required this.isDone,
    required this.isCurrent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color circleColor = isDone
        ? AppColors.gold
        : isCurrent
            ? AppColors.accent
            : Colors.white;
    final Color shadowColor = isDone
        ? const Color(0xFFB58022)
        : isCurrent
            ? const Color(0xFF964A32)
            : const Color(0xFFD5CFC4);

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          if (isCurrent)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.accent, width: 1.5),
              ),
              child: const Text(
                'СЕГОДНЯ • СТАРТ',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: isDone || isCurrent ? Colors.white : AppColors.border,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isDone ? '✓' : edition.flagEmoji,
                  style: TextStyle(
                    fontSize: isDone ? 22 : 20,
                    fontWeight: FontWeight.bold,
                    color: isDone ? Colors.white : AppColors.textMain,
                  ),
                ),
                Text(
                  'День ${edition.dayNumber}',
                  style: TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: (isDone || isCurrent) ? Colors.white : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 150,
            child: Text(
              edition.countryName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ЭКРАН КАРТОЧЕК ДНЯ (4 ЭКРАНА СТОРИС БЕЗ ОЗВУЧКИ ТЕКСТА И БЕЗ ТАЙМЕРА ФОКУСА)
// ============================================================================

class DayStoriesModalScreen extends StatefulWidget {
  final DailyEdition edition;
  final bool isCompleted;
  final bool isPhraseSaved;
  final String initialReflection;
  final bool isPlayingAmbient;
  final VoidCallback onToggleAmbient;
  final VoidCallback onSavePhrase;
  final VoidCallback onCompleteDay;
  final ValueChanged<String> onUpdateReflection;

  const DayStoriesModalScreen({
    super.key,
    required this.edition,
    required this.isCompleted,
    required this.isPhraseSaved,
    required this.initialReflection,
    required this.isPlayingAmbient,
    required this.onToggleAmbient,
    required this.onSavePhrase,
    required this.onCompleteDay,
    required this.onUpdateReflection,
  });

  @override
  State<DayStoriesModalScreen> createState() => _DayStoriesModalScreenState();
}

class _DayStoriesModalScreenState extends State<DayStoriesModalScreen> {
  final PageController _pageController = PageController();
  late final TextEditingController _reflectionController;
  int _cardIndex = 0;
  bool _phraseRevealed = false;
  late bool _completedLocal;
  late bool _savedLocal;
  late bool _soundLocal;

  @override
  void initState() {
    super.initState();
    _reflectionController = TextEditingController(text: widget.initialReflection);
    _completedLocal = widget.isCompleted;
    _savedLocal = widget.isPhraseSaved;
    _soundLocal = widget.isPlayingAmbient;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _reflectionController.dispose();
    super.dispose();
  }

  void _sharePostcard() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Открытка дня готова'),
        content: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.edition.fallbackGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '📍 ${widget.edition.locationName}',
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.edition.quoteText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '— ${widget.edition.quoteAuthor}',
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Искра Дня • 90 дней вдохновения',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  color: AppColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(
                ClipboardData(
                  text:
                      '${widget.edition.quoteText}\n— ${widget.edition.quoteAuthor}\n(${widget.edition.locationName})',
                ),
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Цитата и локация скопированы в буфер обмена!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Скопировать текст'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ed = widget.edition;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Шапка сторис
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'ДЕНЬ ${ed.dayNumber} ИЗ 90 • МЕСЯЦ ${ed.monthNumber}',
                          style: const TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Text(
                          ed.themeTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _sharePostcard,
                    icon: const Icon(Icons.ios_share_rounded),
                    tooltip: 'Открытка дня',
                  ),
                ],
              ),
            ),

            // 4 полоски прогресса
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: List.generate(4, (i) {
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i <= _cardIndex
                            ? AppColors.accent
                            : const Color(0xFFE0D9CE),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // 4 карточки
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) {
                  HapticFeedback.selectionClick();
                  setState(() => _cardIndex = idx);
                },
                children: [
                  _buildCard1PhotoAndQuote(ed),
                  _buildCard2Story(ed),
                  _buildCard3Language(ed),
                  _buildCard4Challenge(ed),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 4),
              child: Text(
                _cardIndex < 3
                    ? 'Свайпни влево для следующей карточки →'
                    : 'Карточка 4 из 4',
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // КАРТОЧКА 1: Фото места + индивидуальный звук локации + цитата
  Widget _buildCard1PhotoAndQuote(DailyEdition ed) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              ed.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: ed.fallbackGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.fromRGBO(0, 0, 0, 0.32),
                    Color.fromRGBO(0, 0, 0, 0.12),
                    Color.fromRGBO(0, 0, 0, 0.85),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${ed.flagEmoji} ${ed.locationName}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          widget.onToggleAmbient();
                          setState(() => _soundLocal = !_soundLocal);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _soundLocal ? AppColors.accent : Colors.black45,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _soundLocal
                                    ? Icons.graphic_eq_rounded
                                    : Icons.volume_off_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _soundLocal ? ed.soundscape.title : 'Звук места',
                                style: const TextStyle(
                                  fontFamily: 'sans-serif',
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'ЦИТАТА ДНЯ',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    ed.quoteText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '— ${ed.quoteAuthor}',
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      color: Colors.white70,
                      fontSize: 15,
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

  // КАРТОЧКА 2: История человека (только для спокойного чтения, без автоозвучки)
  Widget _buildCard2Story(DailyEdition ed) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ИСТОРИЯ ЧЕЛОВЕКА',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ed.storyTitle,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${ed.personName} • ${ed.personRole}',
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(color: AppColors.border),
              ),
              ...ed.storyParagraphs.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    p,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.55,
                      color: Color(0xFF2B2926),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F1EA),
                  borderRadius: BorderRadius.circular(16),
                  border: const Border(
                    left: BorderSide(color: AppColors.accent, width: 4),
                  ),
                ),
                child: Text(
                  ed.keyTakeaway,
                  style: const TextStyle(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // КАРТОЧКА 3: Новая фраза на иностранном языке
  Widget _buildCard3Language(DailyEdition ed) {
    final phrase = ed.phrase;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'ФРАЗА ДНЯ • ${phrase.language.toUpperCase()}',
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const Spacer(),
            Text(
              phrase.original,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 29,
                fontWeight: FontWeight.bold,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              phrase.transcription,
              style: const TextStyle(
                fontFamily: 'sans-serif',
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _phraseRevealed = !_phraseRevealed);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _phraseRevealed ? Colors.white : Colors.white12,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: _phraseRevealed
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            phrase.translation,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            phrase.dialogue,
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 14,
                              height: 1.4,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.touch_app_rounded, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Нажми, чтобы открыть перевод',
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  widget.onSavePhrase();
                  setState(() => _savedLocal = !_savedLocal);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  _savedLocal ? Icons.check_circle : Icons.bookmark_add_outlined,
                ),
                label: Text(
                  _savedLocal
                      ? 'В словаре (повторение 1→3→7 дн.)'
                      : 'Добавить в повторение (1, 3, 7 дней)',
                  style: const TextStyle(fontFamily: 'sans-serif'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // КАРТОЧКА 4: Микро-действие + Вопрос для рефлексии
  Widget _buildCard4Challenge(DailyEdition ed) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.border),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'МИКРО-ВЫЗОВ НА 2 МИНУТЫ',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ed.challengeText,
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _completedLocal
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          widget.onCompleteDay();
                          setState(() => _completedLocal = true);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    disabledBackgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: Icon(
                    _completedLocal ? Icons.verified_rounded : Icons.bolt_rounded,
                  ),
                  label: Text(
                    _completedLocal
                        ? 'Пройдено! Страна ${ed.flagEmoji} открыта на карте'
                        : 'Отметить день пройденным (+25 XP)',
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Divider(color: AppColors.border),
              ),
              const Text(
                'Личный вопрос дня',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                ed.reflectionQuestion,
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 14,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reflectionController,
                maxLines: 3,
                style: const TextStyle(fontFamily: 'sans-serif', fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Твои мысли сохраняются в личном дневнике...',
                  filled: true,
                  fillColor: AppColors.bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
                onChanged: widget.onUpdateReflection,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// ВКЛАДКА 2: ПАСПОРТ (КАРТА МИРА + ПОВТОРЕНИЕ ФРАЗ 1, 3, 7 ДНЕЙ)
// ============================================================================

class _PassportTab extends StatelessWidget {
  final List<DailyEdition> editions;
  final Set<int> completedDays;
  final List<SavedPhraseProgress> savedPhrases;
  final int virtualReviewDay;
  final ValueChanged<DailyEdition> onOpenDay;
  final VoidCallback onAdvanceReviewDay;
  final ValueChanged<SavedPhraseProgress> onReviewPhrase;

  const _PassportTab({
    required this.editions,
    required this.completedDays,
    required this.savedPhrases,
    required this.virtualReviewDay,
    required this.onOpenDay,
    required this.onAdvanceReviewDay,
    required this.onReviewPhrase,
  });

  @override
  Widget build(BuildContext context) {
    // Уникальные локации из первых 15 базовых стран для наглядных пинов
    final Map<String, DailyEdition> uniqueCountries = {};
    for (final ed in editions.take(15)) {
      uniqueCountries[ed.countryName] = ed;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Карта открытых стран',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Проходи дни маршрута, чтобы зажигать новые точки на карте мира.',
          style: TextStyle(
            fontFamily: 'sans-serif',
            fontSize: 13,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 14),

        // ИНТЕРАКТИВНАЯ КАРТА МИРА
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: const Color(0xFF1A2F2A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.primary),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _WorldMapPainter(),
                    ),
                    ...uniqueCountries.values.map((ed) {
                      final bool unlocked = editions
                          .where((item) => item.countryName == ed.countryName)
                          .any((item) => completedDays.contains(item.dayNumber));

                      return Positioned(
                        left: ed.mapX * constraints.maxWidth - 12,
                        top: ed.mapY * constraints.maxHeight - 12,
                        child: GestureDetector(
                          onTap: () => onOpenDay(ed),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: unlocked
                                  ? AppColors.accent
                                  : Colors.white24,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: unlocked ? AppColors.gold : Colors.white54,
                                width: 2,
                              ),
                              boxShadow: unlocked
                                  ? [
                                      const BoxShadow(
                                        color: AppColors.accent,
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              ed.flagEmoji,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Штампы стран
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: uniqueCountries.values.map((ed) {
            final bool unlocked = editions
                .where((item) => item.countryName == ed.countryName)
                .any((item) => completedDays.contains(item.dayNumber));
            return Opacity(
              opacity: unlocked ? 1.0 : 0.45,
              child: Chip(
                avatar: Text(ed.flagEmoji),
                label: Text(
                  ed.countryName,
                  style: const TextStyle(fontFamily: 'sans-serif', fontSize: 12),
                ),
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: unlocked ? AppColors.accent : AppColors.border,
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 26),

        // ИНТЕРВАЛЬНОЕ ПОВТОРЕНИЕ ФРАЗ (1, 3, 7 ДНЕЙ)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Повторение фраз (1 → 3 → 7 дн.)',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              onPressed: onAdvanceReviewDay,
              icon: const Icon(Icons.fast_forward_rounded, size: 16),
              label: Text(
                'День $virtualReviewDay (+1д)',
                style: const TextStyle(fontFamily: 'sans-serif', fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (savedPhrases.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Сохраняй фразы на 3-й карточке дня — они появятся здесь с графиком повторения через 1, 3 и 7 дней.',
              style: TextStyle(
                fontFamily: 'sans-serif',
                color: AppColors.textMuted,
              ),
            ),
          )
        else
          ...savedPhrases.map((phrase) {
            final bool isDue = virtualReviewDay >= phrase.dueAtVirtualDay && phrase.stage < 3;
            final String stageLabel = phrase.stage == 0
                ? 'Этап 1 день'
                : phrase.stage == 1
                    ? 'Этап 3 дня'
                    : phrase.stage == 2
                        ? 'Этап 7 дней'
                        : 'Закреплено ✓';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDue ? AppColors.accent : AppColors.border,
                  width: isDue ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${phrase.language} • $stageLabel',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDue ? AppColors.accent : AppColors.primary,
                        ),
                      ),
                      if (phrase.stage < 3)
                        Text(
                          isDue
                              ? 'Пора повторить!'
                              : 'Повтор на день ${phrase.dueAtVirtualDay}',
                          style: const TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    phrase.original,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${phrase.transcription} — ${phrase.translation}',
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (isDue) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => onReviewPhrase(phrase),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Вспомнил! Перевести на следующий этап (+10 XP)',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _WorldMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;

    for (int i = 1; i < 6; i++) {
      final y = size.height * i / 6;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int i = 1; i < 10; i++) {
      final x = size.width * i / 10;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final landPaint = Paint()..color = const Color(0xFF2D4F43);

    // Стилизованные материки
    void drawContinent(List<Offset> pts) {
      final path = Path()
        ..moveTo(pts.first.dx * size.width, pts.first.dy * size.height);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx * size.width, p.dy * size.height);
      }
      path.close();
      canvas.drawPath(path, landPaint);
    }

    // Северная Америка
    drawContinent([
      const Offset(0.08, 0.18),
      const Offset(0.32, 0.16),
      const Offset(0.28, 0.42),
      const Offset(0.16, 0.44),
    ]);
    // Южная Америка
    drawContinent([
      const Offset(0.25, 0.50),
      const Offset(0.37, 0.55),
      const Offset(0.32, 0.86),
      const Offset(0.24, 0.78),
    ]);
    // Европа и Азия
    drawContinent([
      const Offset(0.43, 0.16),
      const Offset(0.89, 0.18),
      const Offset(0.86, 0.50),
      const Offset(0.62, 0.48),
      const Offset(0.44, 0.38),
    ]);
    // Африка
    drawContinent([
      const Offset(0.44, 0.41),
      const Offset(0.61, 0.43),
      const Offset(0.57, 0.77),
      const Offset(0.46, 0.68),
    ]);
    // Австралия и Океания
    drawContinent([
      const Offset(0.76, 0.62),
      const Offset(0.93, 0.64),
      const Offset(0.92, 0.84),
      const Offset(0.77, 0.80),
    ]);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// ВКЛАДКА 3: ПРОФИЛЬ (ЗАМОРОЗКА СЕРИИ, DUO STREAK, КАПСУЛА ВРЕМЕНИ, ДНЕВНИК)
// ============================================================================

class _ProfileTab extends StatelessWidget {
  final String userName;
  final String userAvatar;
  final int streakDays;
  final int freezeCount;
  final int xp;
  final int completedCount;
  final int duoStreakDays;
  final bool duoSparkSent;
  final Map<int, String> reflections;
  final List<DailyEdition> editions;
  final List<TimeCapsuleItem> capsules;
  final void Function(String name, String avatar) onUpdateProfile;
  final VoidCallback onSimulateMissedDay;
  final VoidCallback onBuyFreeze;
  final VoidCallback onSendDuoSpark;
  final void Function(int days, String text) onAddCapsule;
  final ValueChanged<String> onOpenCapsule;

  const _ProfileTab({
    required this.userName,
    required this.userAvatar,
    required this.streakDays,
    required this.freezeCount,
    required this.xp,
    required this.completedCount,
    required this.duoStreakDays,
    required this.duoSparkSent,
    required this.reflections,
    required this.editions,
    required this.capsules,
    required this.onUpdateProfile,
    required this.onSimulateMissedDay,
    required this.onBuyFreeze,
    required this.onSendDuoSpark,
    required this.onAddCapsule,
    required this.onOpenCapsule,
  });

  void _showEditProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: userName);
    String pickedAvatar = userAvatar;
    const avatars = ['🧭', '🏔️', '🌊', '🌿', '🦉', '✨'];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AppColors.bg,
          title: const Text('Настройка профиля'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                children: avatars.map((a) {
                  return ChoiceChip(
                    label: Text(a, style: const TextStyle(fontSize: 20)),
                    selected: pickedAvatar == a,
                    onSelected: (_) => setModalState(() => pickedAvatar = a),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Твоё имя',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                final clean = nameCtrl.text.trim();
                if (clean.isNotEmpty) {
                  onUpdateProfile(clean, pickedAvatar);
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  void _showNewCapsuleDialog(BuildContext context) {
    final textCtrl = TextEditingController();
    int selectedDays = 30;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AppColors.bg,
          title: const Text('Письмо себе в будущее'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 30, label: Text('Через 30 дн.')),
                  ButtonSegment(value: 90, label: Text('Через 90 дн.')),
                ],
                selected: {selectedDays},
                onSelectionChanged: (val) =>
                    setModalState(() => selectedDays = val.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Какую цель ты хочешь реализовать к этому дню?',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                if (textCtrl.text.trim().isNotEmpty) {
                  onAddCapsule(selectedDays, textCtrl.text.trim());
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Запечатать'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int level = (xp ~/ 100) + 1;
    final double levelProgress = (xp % 100) / 100.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Карточка пользователя
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: const Color(0xFFE9F0ED),
                    child: Text(userAvatar, style: const TextStyle(fontSize: 28)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Уровень $level • Пройдено $completedCount из 90 дней',
                          style: const TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _showEditProfileDialog(context),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: levelProgress,
                  minHeight: 10,
                  backgroundColor: const Color(0xFFEDE7DD),
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ЗАМОРОЗКА СЕРИИ ПРИ ПРОПУСКЕ
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('❄️', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Заморозка серии: $freezeCount шт.',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Если пропустишь день, заморозка автоматически сохранит твою серию.',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onBuyFreeze,
                      child: const Text(
                        '+1 заморозка (50 XP)',
                        style: TextStyle(fontFamily: 'sans-serif', fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onSimulateMissedDay,
                      child: const Text(
                        'Тест пропуска дня',
                        style: TextStyle(fontFamily: 'sans-serif', fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ПАРНАЯ СЕРИЯ (DUO STREAK)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF3EFE8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Text('🤝', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Парная серия: $duoStreakDays дн.',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Напарник: Алина К.',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: duoSparkSent ? null : onSendDuoSpark,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  duoSparkSent ? 'Отправлено ✨' : 'Отправить ✨',
                  style: const TextStyle(fontFamily: 'sans-serif', fontSize: 12),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // КАПСУЛА ВРЕМЕНИ
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Капсула времени',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: () => _showNewCapsuleDialog(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Написать',
                      style: TextStyle(fontFamily: 'sans-serif'),
                    ),
                  ),
                ],
              ),
              if (capsules.isEmpty)
                const Text(
                  'Напиши письмо себе на 30 или 90 дней вперёд.',
                  style: TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                )
              else
                ...capsules.map(
                  (c) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      c.opened ? Icons.drafts_outlined : Icons.lock_clock_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      c.opened ? c.message : 'Запечатано на ${c.unlockDays} дн.',
                      style: const TextStyle(fontFamily: 'sans-serif', fontSize: 14),
                    ),
                    trailing: c.opened
                        ? null
                        : TextButton(
                            onPressed: () => onOpenCapsule(c.id),
                            child: const Text('Открыть'),
                          ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // ЛИЧНЫЙ ДНЕВНИК РЕФЛЕКСИИ
        const Text(
          'Личный дневник рефлексии',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (reflections.entries.where((e) => e.value.trim().isNotEmpty).isEmpty)
          const Text(
            'Ответы на вопросы дня с 4-й карточки будут сохраняться здесь.',
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          )
        else
          ...reflections.entries
              .where((e) => e.value.trim().isNotEmpty)
              .map((entry) {
            final ed = editions[(entry.key - 1).clamp(0, editions.length - 1)];
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'День ${entry.key} • ${ed.countryName}',
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.value,
                    style: const TextStyle(fontFamily: 'sans-serif', fontSize: 14),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
