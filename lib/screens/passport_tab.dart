import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/app_models.dart';
import '../services/storage_service.dart';

class PassportTab extends StatefulWidget {
  final List<DailyEdition> allDays;
  final VoidCallback onChanged;

  const PassportTab({
    super.key,
    required this.allDays,
    required this.onChanged,
  });

  @override
  State<PassportTab> createState() => _PassportTabState();
}

class _PassportTabState extends State<PassportTab> {
  final FlutterTts _tts = FlutterTts();

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _speak(String text, String locale) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(locale);
      await _tts.setSpeechRate(0.45);
      await _tts.speak(text);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final store = StorageService.instance;
    final discoveredDays = widget.allDays
        .where((d) => store.completedDays.contains(d.dayNumber))
        .toList();

    final uniqueCountries = <String, DailyEdition>{};
    for (final d in discoveredDays) {
      uniqueCountries[d.countryName] = d;
    }

    final duePhrases = store.savedPhrases
        .where((p) => p.stage < 3 && store.virtualDayOffset >= p.dueAtVirtualDay)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Паспорт Путешественника',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Открыто стран: ${uniqueCountries.length} • Пройдено дней: ${discoveredDays.length} из 90',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 18),

            // Карта мира
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: const Color(0xFF1E372E),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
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
                        ...widget.allDays.map((day) {
                          final unlocked =
                              store.completedDays.contains(day.dayNumber);
                          final left = day.mapX * constraints.maxWidth - 7;
                          final top = day.mapY * constraints.maxHeight - 7;
                          return Positioned(
                            left: left.clamp(6.0, constraints.maxWidth - 20),
                            top: top.clamp(6.0, constraints.maxHeight - 20),
                            child: Tooltip(
                              message: '${day.flagEmoji} ${day.locationName}',
                              child: Container(
                                width: unlocked ? 14 : 6,
                                height: unlocked ? 14 : 6,
                                decoration: BoxDecoration(
                                  color: unlocked
                                      ? AppColors.gold
                                      : Colors.white.withOpacity(0.22),
                                  shape: BoxShape.circle,
                                  border: unlocked
                                      ? Border.all(
                                          color: Colors.white, width: 1.5)
                                      : null,
                                  boxShadow: unlocked
                                      ? [
                                          BoxShadow(
                                            color: AppColors.gold
                                                .withOpacity(0.75),
                                            blurRadius: 8,
                                          )
                                        ]
                                      : null,
                                ),
                              ),
                            ),
                          );
                        }),
                        Positioned(
                          left: 14,
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.45),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              '✨ Завершай дни, чтобы зажигать точки на карте',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 22),

            // Интервальное повторение фраз 1 -> 3 -> 7 дней
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('🧠', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Тренажёр фраз (1 → 3 → 7 дней)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: duePhrases.isEmpty
                              ? AppColors.primary.withOpacity(0.1)
                              : AppColors.accent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          duePhrases.isEmpty
                              ? 'Всё повторено'
                              : 'На повторе: ${duePhrases.length}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: duePhrases.isEmpty
                                ? AppColors.primary
                                : AppColors.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (store.savedPhrases.isEmpty)
                    const Text(
                      'Пройди День 1, чтобы первая иностранная фраза попала в интервальный тренажёр.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    )
                  else if (duePhrases.isEmpty)
                    Text(
                      'Отлично! Все ${store.savedPhrases.length} изученных фраз закреплены. Новые карточки появятся завтра.',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 13),
                    )
                  else
                    ...duePhrases.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${item.language} • Этап ${item.stage + 1} из 3',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.volume_up_rounded,
                                      size: 20, color: AppColors.primary),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () =>
                                      _speak(item.original, item.ttsLocale),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.original,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              item.transcription,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Перевод: ${item.translation}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () async {
                                  final idx = store.savedPhrases.indexWhere(
                                      (p) => p.dayNumber == item.dayNumber);
                                  if (idx != -1) {
                                    final nextStage = item.stage + 1;
                                    final nextInterval = nextStage == 1
                                        ? 3
                                        : nextStage == 2
                                            ? 7
                                            : 30;
                                    store.savedPhrases[idx] = item.copyWith(
                                      stage: nextStage,
                                      dueAtVirtualDay:
                                          store.virtualDayOffset + nextInterval,
                                    );
                                    store.xp += 15;
                                    await store.saveAll();
                                    widget.onChanged();
                                    setState(() {});
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Помню! Закрепить (+15 XP)'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 22),
            const Text(
              'Коллекция штампов стран',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (uniqueCountries.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Твой паспорт пока чист. Заверши День 1, чтобы получить первый штамп Норвегии 🇳🇴!',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              )
            else
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: uniqueCountries.values.map((d) {
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(d.flagEmoji,
                                style: const TextStyle(fontSize: 26)),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'ДЕНЬ ${d.dayNumber}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.countryName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              d.locationName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _WorldMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..strokeWidth = 1;

    for (int i = 1; i < 6; i++) {
      final y = size.height * i / 6;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int i = 1; i < 10; i++) {
      final x = size.width * i / 10;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final landPaint = Paint()..color = const Color(0xFF365E4F);

    final northAmerica = Path()
      ..moveTo(size.width * 0.08, size.height * 0.18)
      ..lineTo(size.width * 0.28, size.height * 0.16)
      ..lineTo(size.width * 0.30, size.height * 0.38)
      ..lineTo(size.width * 0.20, size.height * 0.48)
      ..lineTo(size.width * 0.12, size.height * 0.36)
      ..close();
    canvas.drawPath(northAmerica, landPaint);

    final southAmerica = Path()
      ..moveTo(size.width * 0.25, size.height * 0.54)
      ..lineTo(size.width * 0.37, size.height * 0.58)
      ..lineTo(size.width * 0.33, size.height * 0.88)
      ..lineTo(size.width * 0.27, size.height * 0.84)
      ..close();
    canvas.drawPath(southAmerica, landPaint);

    final eurasia = Path()
      ..moveTo(size.width * 0.43, size.height * 0.16)
      ..lineTo(size.width * 0.88, size.height * 0.18)
      ..lineTo(size.width * 0.86, size.height * 0.46)
      ..lineTo(size.width * 0.68, size.height * 0.48)
      ..lineTo(size.width * 0.45, size.height * 0.38)
      ..close();
    canvas.drawPath(eurasia, landPaint);

    final africa = Path()
      ..moveTo(size.width * 0.45, size.height * 0.42)
      ..lineTo(size.width * 0.61, size.height * 0.44)
      ..lineTo(size.width * 0.58, size.height * 0.78)
      ..lineTo(size.width * 0.49, size.height * 0.72)
      ..close();
    canvas.drawPath(africa, landPaint);

    final australia = Path()
      ..moveTo(size.width * 0.79, size.height * 0.64)
      ..lineTo(size.width * 0.91, size.height * 0.64)
      ..lineTo(size.width * 0.90, size.height * 0.80)
      ..lineTo(size.width * 0.79, size.height * 0.78)
      ..close();
    canvas.drawPath(australia, landPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
