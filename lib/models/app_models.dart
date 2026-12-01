import 'package:flutter/material.dart';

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

enum UserFocusGoal {
  courage('Смелость и старт', 'Преодолеть прокрастинацию и решиться на новый шаг', '🧭'),
  discipline('Железная дисциплина', 'Выстроить спокойный ежедневный ритм без выгорания', '🏔️'),
  clarity('Ясность и спокойствие', 'Убрать лишний шум и научиться держать фокус', '🌊'),
  horizons('Новые горизонты', 'Расширить кругозор, учить языки и открывать мир', '🌍');

  final String title;
  final String subtitle;
  final String emoji;
  const UserFocusGoal(this.title, this.subtitle, this.emoji);
}

class PhraseItem {
  final String language;
  final String ttsLocale;
  final String original;
  final String transcription;
  final String translation;
  final String dialogue;

  const PhraseItem({
    required this.language,
    required this.ttsLocale,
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
  final double mapX;
  final double mapY;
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
  final String quickChallenge2Min;
  final String deepChallenge10Min;
  final List<String> actionTriggerChips;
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
    required this.quickChallenge2Min,
    required this.deepChallenge10Min,
    required this.actionTriggerChips,
    required this.reflectionQuestion,
  });
}

class SavedPhraseProgress {
  final int dayNumber;
  final String language;
  final String ttsLocale;
  final String original;
  final String transcription;
  final String translation;
  final int stage; // 0 = через 1 день, 1 = через 3 дня, 2 = через 7 дней, 3 = закреплено
  final int dueAtVirtualDay;

  const SavedPhraseProgress({
    required this.dayNumber,
    required this.language,
    required this.ttsLocale,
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
      ttsLocale: ttsLocale,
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
        'ttsLocale': ttsLocale,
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
      ttsLocale: (json['ttsLocale'] as String?) ?? 'en-US',
      original: json['original'] as String,
      transcription: json['transcription'] as String,
      translation: json['translation'] as String,
      stage: json['stage'] as int,
      dueAtVirtualDay: json['dueAtVirtualDay'] as int,
    );
  }
}

class ActionArtifact {
  final int dayNumber;
  final String countryName;
  final String flagEmoji;
  final String modeLabel;
  final String commitmentTrigger;
  final String outcomeNote;
  final String dateLabel;

  const ActionArtifact({
    required this.dayNumber,
    required this.countryName,
    required this.flagEmoji,
    required this.modeLabel,
    required this.commitmentTrigger,
    required this.outcomeNote,
    required this.dateLabel,
  });

  Map<String, dynamic> toJson() => {
        'dayNumber': dayNumber,
        'countryName': countryName,
        'flagEmoji': flagEmoji,
        'modeLabel': modeLabel,
        'commitmentTrigger': commitmentTrigger,
        'outcomeNote': outcomeNote,
        'dateLabel': dateLabel,
      };

  factory ActionArtifact.fromJson(Map<String, dynamic> json) => ActionArtifact(
        dayNumber: json['dayNumber'] as int,
        countryName: json['countryName'] as String,
        flagEmoji: json['flagEmoji'] as String,
        modeLabel: json['modeLabel'] as String,
        commitmentTrigger: json['commitmentTrigger'] as String,
        outcomeNote: json['outcomeNote'] as String,
        dateLabel: json['dateLabel'] as String,
      );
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
