import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

class ProfileTab extends StatefulWidget {
  final VoidCallback onChanged;
  const ProfileTab({super.key, required this.onChanged});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final TextEditingController _capsuleController = TextEditingController();
  int _selectedUnlockDays = 30;

  @override
  void dispose() {
    _capsuleController.dispose();
    super.dispose();
  }

  void _openPrivacyPolicy() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(24),
          children: const [
            Text(
              'Политика конфиденциальности «Искра Дня»',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 12),
            Text(
              '1. Локальное хранение данных
'
              'Все ваши записи дневника, выбранные действия, капсулы времени, прогресс маршрута и настройки уведомлений хранятся локально в защищённой памяти вашего устройства. Мы не передаём ваши личные заметки третьим лицам.

'
              '2. Уведомления
'
              'Приложение запрашивает разрешение на отправку локальных уведомлений исключительно для одного утреннего напоминания в выбранное вами время.

'
              '3. Сетевые запросы
'
              'Подключение к интернету используется только для загрузки и кэширования фотографий локаций.

'
              '4. Управление и удаление данных
'
              'Вы можете в любой момент полностью очистить все сохранённые данные в разделе «Настройки → Сбросить весь прогресс».',
              style: TextStyle(fontSize: 14, height: 1.55, color: AppColors.textMain),
            ),
          ],
        ),
      ),
    );
  }

  void _openDuoPartnerDialog() {
    final store = StorageService.instance;
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Парная серия (Duo Streak)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Твой код приглашения: ${store.myInviteCode}',
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Отправь свой код другу или введи код друга ниже, чтобы вести общую серию:',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Имя напарника',
                hintText: 'Например, Алина',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Код друга',
                hintText: 'ISKRA-1234',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Share.share(
                '🧭 Присоединяйся ко мне в приложении «Искра Дня»! Мой код для парной серии: ${store.myInviteCode}',
              );
            },
            child: const Text('Поделиться кодом'),
          ),
          ElevatedButton(
            onPressed: () async {
              final pName = nameCtrl.text.trim();
              final pCode = codeCtrl.text.trim().toUpperCase();
              if (pName.isNotEmpty) {
                store.partnerName = pName;
                store.partnerCode = pCode.isNotEmpty ? pCode : 'ISKRA-FRIEND';
                store.duoStreakDays = store.streakCount > 0 ? 1 : 0;
                store.partnerDoneToday = true;
                await store.saveAll();
                widget.onChanged();
                if (mounted) setState(() {});
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Связать'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StorageService.instance;
    final level = (store.xp ~/ 150) + 1;
    final xpInLevel = store.xp % 150;
    final timeStr =
        '${store.reminderHour.toString().padLeft(2, '0')}:${store.reminderMinute.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Шапка профиля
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
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(store.userAvatar,
                              style: const TextStyle(fontSize: 30)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              store.userName,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Уровень $level • ${store.focusGoal.title}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: xpInLevel / 150,
                      minHeight: 8,
                      backgroundColor: AppColors.bg,
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Опыт: ${store.xp} XP',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      Text('${150 - xpInLevel} XP до уровня ${level + 1}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Артефакты Моста Действия
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('🏅', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Артефакты действий (${store.actionArtifacts.length})',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (store.actionArtifacts.isEmpty)
                    const Text(
                      'Завершай 4-ю карточку «Мост действия», чтобы собирать персональные артефакты своих реальных поступков.',
                      style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                    )
                  else
                    ...store.actionArtifacts.take(5).map(
                          (art) => Container(
                            margin: const EdgeInsets.only(top: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppColors.gold.withOpacity(0.45)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${art.flagEmoji} День ${art.dayNumber} • ${art.modeLabel}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      art.dateLabel,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  art.outcomeNote,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Условие: ${art.commitmentTrigger}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Заморозка и Парная серия
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('❄️ Заморозка',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            Text('${store.freezeCount}/2',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.freeze)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Автоматически спасёт серию при пропуске суток.',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: store.freezeCount < 2 && store.xp >= 100
                                ? () async {
                                    store.xp -= 100;
                                    store.freezeCount += 1;
                                    await store.saveAll();
                                    widget.onChanged();
                                    setState(() {});
                                  }
                                : null,
                            child: const Text('+1 (100 XP)',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('🤝 Вдвоём',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(
                          store.partnerName != null
                              ? '${store.partnerName}: серия ${store.duoStreakDays} дн.'
                              : 'Код: ${store.myInviteCode}',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _openDuoPartnerDialog,
                            child: Text(
                              store.partnerName != null
                                  ? 'Напарник'
                                  : 'Пригласить',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Капсула времени
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Text('⏳', style: TextStyle(fontSize: 22)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Капсула времени себе в будущее',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _capsuleController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Напиши послание себе через 30 или 90 дней...',
                      filled: true,
                      fillColor: AppColors.bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Через 30 дн.'),
                        selected: _selectedUnlockDays == 30,
                        onSelected: (_) =>
                            setState(() => _selectedUnlockDays = 30),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Через 90 дн.'),
                        selected: _selectedUnlockDays == 90,
                        onSelected: (_) =>
                            setState(() => _selectedUnlockDays = 90),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () async {
                          final txt = _capsuleController.text.trim();
                          if (txt.isEmpty) return;
                          final now = DateTime.now();
                          store.timeCapsules.insert(
                            0,
                            TimeCapsuleItem(
                              id: now.millisecondsSinceEpoch.toString(),
                              createdAtLabel:
                                  '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}',
                              unlockDays: _selectedUnlockDays,
                              message: txt,
                              opened: false,
                            ),
                          );
                          _capsuleController.clear();
                          await store.saveAll();
                          if (mounted) setState(() {});
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Запечатать'),
                      ),
                    ],
                  ),
                  if (store.timeCapsules.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ...store.timeCapsules.map(
                      (c) => Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Text(c.opened ? '📬' : '🔒',
                                style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'От ${c.createdAtLabel} • на ${c.unlockDays} дн.',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.opened
                                        ? c.message
                                        : 'Запечатано до завершения срока',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            if (!c.opened)
                              TextButton(
                                onPressed: () async {
                                  final idx = store.timeCapsules
                                      .indexWhere((el) => el.id == c.id);
                                  if (idx != -1) {
                                    store.timeCapsules[idx] =
                                        c.copyWith(opened: true);
                                    await store.saveAll();
                                    if (mounted) setState(() {});
                                  }
                                },
                                child: const Text('Открыть',
                                    style: TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Настройки, Уведомления, Политика и Тестер суток
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '⚙️ Настройки и управление',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_outlined,
                        color: AppColors.primary),
                    title: const Text('Утреннее уведомление'),
                    subtitle: Text('Каждый день в $timeStr'),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                              hour: store.reminderHour,
                              minute: store.reminderMinute),
                        );
                        if (picked != null) {
                          store.reminderHour = picked.hour;
                          store.reminderMinute = picked.minute;
                          await store.saveAll();
                          await NotificationService.instance
                              .scheduleDailyMorningReminder(
                            hour: picked.hour,
                            minute: picked.minute,
                            nextDayNumber: store.maxUnlockedDay,
                          );
                          if (mounted) setState(() {});
                        }
                      },
                      child: const Text('Изменить'),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.send_to_mobile_outlined,
                        color: AppColors.accent),
                    title: const Text('Проверить уведомление сейчас'),
                    subtitle: const Text('Отправит системный пуш на телефон'),
                    onTap: () async {
                      await NotificationService.instance
                          .sendInstantTestNotification(store.maxUnlockedDay);
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.fast_forward_rounded,
                        color: AppColors.primary),
                    title: const Text('Тест: перемотать +1 сутки (00:00)'),
                    subtitle: const Text(
                        'Для проверки открытия следующего дня без ожидания полночи'),
                    onTap: () async {
                      final msg =
                          await store.simulateNextCalendarDayForTesting();
                      widget.onChanged();
                      if (mounted) {
                        setState(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(msg)),
                        );
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.privacy_tip_outlined,
                        color: AppColors.textMuted),
                    title: const Text('Политика конфиденциальности'),
                    onTap: _openPrivacyPolicy,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.restart_alt_rounded,
                        color: Colors.redAccent),
                    title: const Text(
                      'Сбросить весь прогресс',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Сбросить прогресс?'),
                          content: const Text(
                              'Все пройденные дни, артефакты и записи вернутся к Дню 1.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Отмена'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent,
                                  foregroundColor: Colors.white),
                              child: const Text('Сбросить'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await store.resetAllProgress();
                        widget.onChanged();
                        if (mounted) setState(() {});
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
