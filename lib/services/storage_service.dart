import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_models.dart';

class StorageService {
  static final StorageService instance = StorageService._();
  StorageService._();

  late SharedPreferences _prefs;

  // Пользователь и настройки
  bool onboardingCompleted = false;
  String userName = 'Путешественник';
  String userAvatar = '🧭';
  UserFocusGoal focusGoal = UserFocusGoal.courage;
  int reminderHour = 8;
  int reminderMinute = 30;
  bool notificationsEnabled = true;

  // Суточная блокировка и прогресс
  int maxUnlockedDay = 1; // На старте открыт ТОЛЬКО 1-й день
  int pendingNextDay = 1;
  int nextUnlockEpochMs = 0; // Полночь 00:00 следующего дня
  int virtualDayOffset = 0; // Счётчик суток (увеличивается с каждым новым днём)

  // Геймификация
  int streakCount = 0;
  int freezeCount = 2;
  int xp = 0;
  Set<int> completedDays = {};
  Map<int, String> reflections = {};
  List<SavedPhraseProgress> savedPhrases = [];
  List<ActionArtifact> actionArtifacts = [];
  List<TimeCapsuleItem> timeCapsules = [];

  // Парная серия (Duo Streak)
  String myInviteCode = '';
  String? partnerName;
  String? partnerCode;
  int duoStreakDays = 0;
  bool partnerDoneToday = false;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _loadFromPrefs();
    checkMidnightUnlock();
  }

  void _loadFromPrefs() {
    onboardingCompleted = _prefs.getBool('onboardingCompleted') ?? false;
    userName = _prefs.getString('userName') ?? 'Путешественник';
    userAvatar = _prefs.getString('userAvatar') ?? '🧭';
    final goalIdx = _prefs.getInt('focusGoal') ?? 0;
    focusGoal = UserFocusGoal.values[goalIdx.clamp(0, UserFocusGoal.values.length - 1)];
    reminderHour = _prefs.getInt('reminderHour') ?? 8;
    reminderMinute = _prefs.getInt('reminderMinute') ?? 30;
    notificationsEnabled = _prefs.getBool('notificationsEnabled') ?? true;

    maxUnlockedDay = _prefs.getInt('maxUnlockedDay') ?? 1;
    pendingNextDay = _prefs.getInt('pendingNextDay') ?? 1;
    nextUnlockEpochMs = _prefs.getInt('nextUnlockEpochMs') ?? 0;
    virtualDayOffset = _prefs.getInt('virtualDayOffset') ?? 0;

    streakCount = _prefs.getInt('streakCount') ?? 0;
    freezeCount = _prefs.getInt('freezeCount') ?? 2;
    xp = _prefs.getInt('xp') ?? 0;

    final compList = _prefs.getStringList('completedDays') ?? [];
    completedDays = compList.map((e) => int.tryParse(e) ?? 0).where((e) => e > 0).toSet();

    final reflRaw = _prefs.getString('reflections');
    if (reflRaw != null && reflRaw.isNotEmpty) {
      final decoded = jsonDecode(reflRaw) as Map<String, dynamic>;
      reflections = decoded.map((k, v) => MapEntry(int.parse(k), v.toString()));
    } else {
      reflections = {};
    }

    final phrasesRaw = _prefs.getString('savedPhrases');
    if (phrasesRaw != null && phrasesRaw.isNotEmpty) {
      final list = jsonDecode(phrasesRaw) as List<dynamic>;
      savedPhrases = list
          .map((e) => SavedPhraseProgress.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      savedPhrases = [];
    }

    final artifactsRaw = _prefs.getString('actionArtifacts');
    if (artifactsRaw != null && artifactsRaw.isNotEmpty) {
      final list = jsonDecode(artifactsRaw) as List<dynamic>;
      actionArtifacts = list
          .map((e) => ActionArtifact.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      actionArtifacts = [];
    }

    final capsulesRaw = _prefs.getString('timeCapsules');
    if (capsulesRaw != null && capsulesRaw.isNotEmpty) {
      final list = jsonDecode(capsulesRaw) as List<dynamic>;
      timeCapsules = list
          .map((e) => TimeCapsuleItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      timeCapsules = [];
    }

    myInviteCode = _prefs.getString('myInviteCode') ?? '';
    if (myInviteCode.isEmpty) {
      final rnd = math.Random().nextInt(9000) + 1000;
      myInviteCode = 'ISKRA-$rnd';
      _prefs.setString('myInviteCode', myInviteCode);
    }
    partnerName = _prefs.getString('partnerName');
    partnerCode = _prefs.getString('partnerCode');
    duoStreakDays = _prefs.getInt('duoStreakDays') ?? 0;
    partnerDoneToday = _prefs.getBool('partnerDoneToday') ?? false;
  }

  Future<void> saveAll() async {
    await _prefs.setBool('onboardingCompleted', onboardingCompleted);
    await _prefs.setString('userName', userName);
    await _prefs.setString('userAvatar', userAvatar);
    await _prefs.setInt('focusGoal', focusGoal.index);
    await _prefs.setInt('reminderHour', reminderHour);
    await _prefs.setInt('reminderMinute', reminderMinute);
    await _prefs.setBool('notificationsEnabled', notificationsEnabled);

    await _prefs.setInt('maxUnlockedDay', maxUnlockedDay);
    await _prefs.setInt('pendingNextDay', pendingNextDay);
    await _prefs.setInt('nextUnlockEpochMs', nextUnlockEpochMs);
    await _prefs.setInt('virtualDayOffset', virtualDayOffset);

    await _prefs.setInt('streakCount', streakCount);
    await _prefs.setInt('freezeCount', freezeCount);
    await _prefs.setInt('xp', xp);

    await _prefs.setStringList(
      'completedDays',
      completedDays.map((e) => e.toString()).toList(),
    );
    await _prefs.setString(
      'reflections',
      jsonEncode(reflections.map((k, v) => MapEntry(k.toString(), v))),
    );
    await _prefs.setString(
      'savedPhrases',
      jsonEncode(savedPhrases.map((e) => e.toJson()).toList()),
    );
    await _prefs.setString(
      'actionArtifacts',
      jsonEncode(actionArtifacts.map((e) => e.toJson()).toList()),
    );
    await _prefs.setString(
      'timeCapsules',
      jsonEncode(timeCapsules.map((e) => e.toJson()).toList()),
    );

    if (partnerName != null) {
      await _prefs.setString('partnerName', partnerName!);
    } else {
      await _prefs.remove('partnerName');
    }
    if (partnerCode != null) {
      await _prefs.setString('partnerCode', partnerCode!);
    } else {
      await _prefs.remove('partnerCode');
    }
    await _prefs.setInt('duoStreakDays', duoStreakDays);
    await _prefs.setBool('partnerDoneToday', partnerDoneToday);
  }

  /// Проверяет наступление новых календарных суток (после 00:00)
  /// Возвращает информационное сообщение, если сработала заморозка или открылся новый день
  String? checkMidnightUnlock() {
    if (nextUnlockEpochMs <= 0) return null;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs >= nextUnlockEpochMs) {
      // Сколько суток прошло после запланированного открытия
      final diffMs = nowMs - nextUnlockEpochMs;
      final missedFullDays = diffMs ~/ const Duration(days: 1).inMilliseconds;

      String? bannerMessage;
      if (missedFullDays >= 1 && streakCount > 0) {
        if (freezeCount > 0) {
          freezeCount -= 1;
          bannerMessage = '❄️ Сработала заморозка! Твоя серия из $streakCount дн. сохранена.';
        } else {
          streakCount = 0;
          bannerMessage = '🌅 Новый день открыт! Начни новую серию прямо сегодня.';
        }
      }

      if (pendingNextDay > maxUnlockedDay && pendingNextDay <= 90) {
        maxUnlockedDay = pendingNextDay;
      }
      virtualDayOffset += (1 + missedFullDays);
      nextUnlockEpochMs = 0;
      if (partnerName != null) {
        partnerDoneToday = true;
      }
      saveAll();
      return bannerMessage;
    }
    return null;
  }

  /// Оставшееся время до открытия следующего дня (в 00:00)
  Duration? timeUntilNextDayUnlock() {
    if (nextUnlockEpochMs <= 0) return null;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final remaining = nextUnlockEpochMs - nowMs;
    if (remaining <= 0) return Duration.zero;
    return Duration(milliseconds: remaining);
  }

  /// Удобная функция для автора приложения: перемотать +1 календарные сутки для теста
  Future<String> simulateNextCalendarDayForTesting() async {
    virtualDayOffset += 1;
    if (pendingNextDay > maxUnlockedDay && pendingNextDay <= 90) {
      maxUnlockedDay = pendingNextDay;
    } else if (maxUnlockedDay < 90 && completedDays.contains(maxUnlockedDay)) {
      maxUnlockedDay += 1;
      pendingNextDay = maxUnlockedDay;
    }
    nextUnlockEpochMs = 0;
    if (partnerName != null) {
      partnerDoneToday = true;
    }
    await saveAll();
    return '⏩ Перемотано +1 сутки! Теперь открыт День $maxUnlockedDay.';
  }

  Future<void> completeDayWithAction({
    required DailyEdition day,
    required String modeLabel,
    required String commitmentTrigger,
    required String outcomeNote,
  }) async {
    final bool firstTime = !completedDays.contains(day.dayNumber);
    completedDays.add(day.dayNumber);

    final cleanNote = outcomeNote.trim().isNotEmpty
        ? outcomeNote.trim()
        : 'Выполнен шаг: ${day.themeTitle}';
    reflections[day.dayNumber] = cleanNote;

    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';

    actionArtifacts.removeWhere((a) => a.dayNumber == day.dayNumber);
    actionArtifacts.insert(
      0,
      ActionArtifact(
        dayNumber: day.dayNumber,
        countryName: day.countryName,
        flagEmoji: day.flagEmoji,
        modeLabel: modeLabel,
        commitmentTrigger: commitmentTrigger,
        outcomeNote: cleanNote,
        dateLabel: dateStr,
      ),
    );

    if (firstTime) {
      streakCount += 1;
      xp += (modeLabel.contains('10 мин') ? 65 : 40);
      if (partnerName != null) {
        duoStreakDays += 1;
      }

      // Добавляем фразу в интервальное повторение (через 1 -> 3 -> 7 дней)
      final existsPhrase = savedPhrases.any((p) => p.dayNumber == day.dayNumber);
      if (!existsPhrase) {
        savedPhrases.add(
          SavedPhraseProgress(
            dayNumber: day.dayNumber,
            language: day.phrase.language,
            ttsLocale: day.phrase.ttsLocale,
            original: day.phrase.original,
            transcription: day.phrase.transcription,
            translation: day.phrase.translation,
            stage: 0,
            dueAtVirtualDay: virtualDayOffset + 1,
          ),
        );
      }

      // Ставим замок на следующий день строго до наступления 00:00
      if (day.dayNumber < 90 && day.dayNumber == maxUnlockedDay) {
        pendingNextDay = day.dayNumber + 1;
        final tomorrowMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 0);
        nextUnlockEpochMs = tomorrowMidnight.millisecondsSinceEpoch;
      }
    }

    await saveAll();
  }

  Future<void> resetAllProgress() async {
    await _prefs.clear();
    _loadFromPrefs();
    await saveAll();
  }
}
