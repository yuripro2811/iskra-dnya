import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/curriculum_data.dart';
import 'models/app_models.dart';
import 'screens/day_stories_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/passport_tab.dart';
import 'screens/profile_tab.dart';
import 'screens/splash_screen.dart';
import 'services/ambient_audio_service.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  await StorageService.instance.init();
  await NotificationService.instance.init();
  runApp(const IskraDnyaApp());
}

class IskraDnyaApp extends StatefulWidget {
  const IskraDnyaApp({super.key});

  @override
  State<IskraDnyaApp> createState() => _IskraDnyaAppState();
}

class _IskraDnyaAppState extends State<IskraDnyaApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    final store = StorageService.instance;

    return MaterialApp(
      title: 'Искра Дня',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.bg,
        ),
      ),
      home: _showSplash
          ? SplashScreen(
              onFinished: () => setState(() => _showSplash = false),
            )
          : !store.onboardingCompleted
              ? OnboardingScreen(
                  onComplete: () => setState(() {}),
                )
              : const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  final AmbientAudioService _audio = AmbientAudioService();
  late final List<DailyEdition> _allDays;
  Timer? _midnightTicker;
  String? _statusBanner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _allDays = CurriculumRepository.all90Days;
    _statusBanner = StorageService.instance.checkMidnightUnlock();

    // Живой ежесекундный таймер для обновления обратного отсчёта до 00:00
    _midnightTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final banner = StorageService.instance.checkMidnightUnlock();
      if (banner != null && mounted) {
        setState(() => _statusBanner = banner);
      } else if (StorageService.instance.nextUnlockEpochMs > 0 && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final banner = StorageService.instance.checkMidnightUnlock();
      if (mounted) {
        setState(() {
          if (banner != null) _statusBanner = banner;
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTicker?.cancel();
    _audio.dispose();
    super.dispose();
  }

  void _openDayStories(DailyEdition day) {
    final store = StorageService.instance;
    if (day.dayNumber > store.maxUnlockedDay) {
      final rem = store.timeUntilNextDayUnlock();
      final msg = (day.dayNumber == store.pendingNextDay && rem != null)
          ? '🔒 День ${day.dayNumber} откроется после 00:00 (осталось ${_formatDuration(rem)}).'
          : '🔒 Дни открываются последовательно по одному в сутки. Сначала пройди День ${store.maxUnlockedDay}!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => DayStoriesScreen(
          day: day,
          audio: _audio,
          onDayCompleted: () => setState(() {}),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final store = StorageService.instance;
    final duePhrasesCount = store.savedPhrases
        .where((p) => p.stage < 3 && store.virtualDayOffset >= p.dueAtVirtualDay)
        .length;

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildPathTab(),
          PassportTab(
            allDays: _allDays,
            onChanged: () => setState(() {}),
          ),
          ProfileTab(
            onChanged: () => setState(() {}),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          _audio.stop();
          setState(() => _tabIndex = i);
        },
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primary.withOpacity(0.14),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore, color: AppColors.primary),
            label: 'Маршрут',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: duePhrasesCount > 0,
              label: Text('$duePhrasesCount'),
              child: const Icon(Icons.public_outlined),
            ),
            selectedIcon: const Icon(Icons.public, color: AppColors.primary),
            label: 'Паспорт',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppColors.primary),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }

  Widget _buildPathTab() {
    final store = StorageService.instance;
    final currentDayIndex = (store.maxUnlockedDay - 1).clamp(0, 89);
    final currentEdition = _allDays[currentDayIndex];
    final rem = store.timeUntilNextDayUnlock();

    return SafeArea(
      child: Column(
        children: [
          // Верхний бар статистики
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _statPill('🔥', '${store.streakCount} дн.', AppColors.accent),
                _statPill('❄️', '${store.freezeCount}', AppColors.freeze),
                _statPill('✨', '${store.xp} XP', AppColors.gold),
                _statPill(
                  '📅',
                  '${store.completedDays.length}/90',
                  AppColors.primary,
                ),
              ],
            ),
          ),

          if (_statusBanner != null)
            Container(
              width: double.infinity,
              color: AppColors.freeze.withOpacity(0.16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _statusBanner!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _statusBanner = null),
                    child: const Icon(Icons.close, size: 16),
                  ),
                ],
              ),
            ),

          // Карточка текущего статуса (Открытый день ИЛИ Таймер до 00:00)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: rem != null && rem > Duration.zero
                ? Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.hourglass_bottom_rounded,
                              color: AppColors.gold, size: 26),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ДЕНЬ ${store.pendingNextDay} ОТКРОЕТСЯ В 00:00',
                                style: const TextStyle(
                                  color: AppColors.gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Осталось ${_formatDuration(rem)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Text(
                                'Можешь перечитать пройденные дни или повторить фразы',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : GestureDetector(
                    onTap: () => _openDayStories(currentEdition),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.22),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Text(currentEdition.flagEmoji,
                              style: const TextStyle(fontSize: 32)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ВЫПУСК ДНЯ ${currentEdition.dayNumber} ОТКРЫТ',
                                  style: const TextStyle(
                                    color: AppColors.gold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  currentEdition.themeTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  currentEdition.locationName,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Text(
                              'СТАРТ',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),

          // S-образная тропа на 90 уникальных дней
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              itemCount: _allDays.length,
              itemBuilder: (context, index) {
                final day = _allDays[index];
                final showChapterHeader = index == 0 ||
                    _allDays[index - 1].chapterTitle != day.chapterTitle;

                final isDone = store.completedDays.contains(day.dayNumber);
                final isUnlocked = day.dayNumber <= store.maxUnlockedDay;
                final isCurrent = day.dayNumber == store.maxUnlockedDay && !isDone;
                final isTomorrowLocked =
                    day.dayNumber == store.pendingNextDay &&
                        rem != null &&
                        rem > Duration.zero;

                final double waveOffset = math.sin(index * 0.78) * 76.0;

                return Column(
                  children: [
                    if (showChapterHeader)
                      Container(
                        margin: const EdgeInsets.only(top: 16, bottom: 14),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEE8DC),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                day.chapterTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                            Text(
                              'Месяц ${day.monthNumber}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Transform.translate(
                        offset: Offset(waveOffset, 0),
                        child: GestureDetector(
                          onTap: () => _openDayStories(day),
                          child: Column(
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  if (isCurrent)
                                    Container(
                                      width: 84,
                                      height: 84,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.accent
                                              .withOpacity(0.45),
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isDone
                                          ? AppColors.gold
                                          : isCurrent
                                              ? AppColors.accent
                                              : isUnlocked
                                                  ? AppColors.primary
                                                  : const Color(0xFFE3DDD3),
                                      boxShadow: isUnlocked
                                          ? [
                                              BoxShadow(
                                                color: (isDone
                                                        ? AppColors.gold
                                                        : AppColors.accent)
                                                    .withOpacity(0.32),
                                                blurRadius: 10,
                                                offset: const Offset(0, 5),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: !isUnlocked
                                          ? const Icon(
                                              Icons.lock_rounded,
                                              color: AppColors.textMuted,
                                              size: 26,
                                            )
                                          : isDone
                                              ? const Icon(
                                                  Icons.check_rounded,
                                                  color: Colors.white,
                                                  size: 32,
                                                )
                                              : Text(
                                                  '${day.dayNumber}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                    ),
                                  ),
                                  if (isCurrent)
                                    Positioned(
                                      top: -14,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryDark,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'СЕГОДНЯ',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (isTomorrowLocked)
                                    Positioned(
                                      top: -14,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '⏳ ${_formatDuration(rem!)}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isUnlocked
                                    ? '${day.flagEmoji} День ${day.dayNumber}'
                                    : 'День ${day.dayNumber}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isUnlocked
                                      ? AppColors.textMain
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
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
    );
  }

  Widget _statPill(String emoji, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
