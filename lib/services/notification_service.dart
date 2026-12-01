import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await init();
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final bool? grantedAndroid =
        await androidImpl?.requestNotificationsPermission();

    final iosImpl = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final bool? grantedIos = await iosImpl?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    return (grantedAndroid ?? true) && (grantedIos ?? true);
  }

  Future<void> scheduleDailyMorningReminder({
    required int hour,
    required int minute,
    required int nextDayNumber,
  }) async {
    await init();
    await _plugin.cancel(1001);

    final now = DateTime.now();
    var scheduledLocal = DateTime(now.year, now.month, now.day, hour, minute);
    if (scheduledLocal.isBefore(now)) {
      scheduledLocal = scheduledLocal.add(const Duration(days: 1));
    }

    final tzDateTime = tz.TZDateTime.from(scheduledLocal.toUtc(), tz.UTC);

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'iskra_daily_morning',
        'Утренний выпуск Искра Дня',
        channelDescription: 'Ежедневное напоминание об открытии нового дня маршрута',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.zonedSchedule(
        1001,
        '🧭 Новый день открыт — День $nextDayNumber',
        'Новая страна, история человека и 2-минутный шаг уже ждут тебя.',
        tzDateTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // Игнорируем на платформах без системного планировщика
    }
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  Future<void> sendInstantTestNotification(int currentDay) async {
    await requestPermissions();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'iskra_daily_morning',
        'Утренний выпуск Искра Дня',
        channelDescription: 'Проверка утренних уведомлений',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.show(
      2002,
      '✨ Искра Дня • Выпуск №$currentDay',
      'Утренний пуш работает! Пора открыть историю и сделать шаг дня.',
      details,
    );
  }
}
