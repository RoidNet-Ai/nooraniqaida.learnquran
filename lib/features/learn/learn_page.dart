import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/app_update_service.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets_banner.dart';
import '../../data/curriculum.dart';
import '../quiz/quiz_page.dart';

class LearnPage extends ConsumerWidget {
  const LearnPage({super.key});

  /// Lessons that have unreviewed or missed items, else all tried lessons.
  List<int> _reviewLessons(AppState app) {
    final today = dayNumber(DateTime.now());
    final due = <int>{};
    for (final e in app.srs.entries) {
      if (e.value[1] <= today && e.key.startsWith('L')) {
        final n = int.tryParse(e.key.substring(1).split(':').first);
        if (n != null) due.add(n);
      }
    }
    if (due.isNotEmpty) return due.toList();
    return [
      for (var n = 1; n <= lessonCount; n++)
        if (app.lessonBest.containsKey('L$n')) n,
    ];
  }

  /// First lesson not yet passed that the user can open; null when all are done.
  int? _nextLesson(AppState app, bool pro) {
    for (var n = 1; n <= lessonCount; n++) {
      if (!pro && n > IAPConfig.freeLessons) return null;
      if (!app.lessonDone(n)) return n;
    }
    return null;
  }

  int _dueCount(AppState app) {
    final today = dayNumber(DateTime.now());
    return app.srs.values.where((v) => v[1] <= today && v[0] == 0).length;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final scheme = Theme.of(context).colorScheme;
    final done = [for (var n = 1; n <= lessonCount; n++) n]
        .where(app.lessonDone)
        .length;
    final due = _dueCount(app);
    final pro0 = PurchaseService.proUnlocked;
    final next = _nextLesson(app, pro0);
    return UpdateChecker(
      child: Scaffold(
        appBar: AppBar(title: Text(context.t('learnTitle'))),
        bottomNavigationBar: const BannerAdBox(),
        body: ValueListenableBuilder(
          valueListenable: PurchaseService.state,
          builder: (context, _, _) {
            final pro = PurchaseService.proUnlocked;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                HeroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.t('lessonsDone', {
                          'a': '$done',
                          'n': '$lessonCount',
                        }),
                        style: const TextStyle(
                          color: AppColors.heroText,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: done / lessonCount,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.gold,
                        backgroundColor: Colors.white24,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          StatusChip(
                            text: context.t('streakDays', {
                              'n': '${app.streak}',
                            }),
                            good: app.streak > 0,
                          ),
                          StatusChip(
                            text: context.t('xpPoints', {'n': '${app.xp}'}),
                            good: app.xp > 0,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (next != null)
                  Card(
                    color: AppColors.gold.withValues(alpha: 0.25),
                    child: ListTile(
                      leading: const Icon(Icons.play_circle_fill, size: 36),
                      title: Text(
                        context.t('continueLesson', {'n': '$next'}),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(context.t('lesson${next}Title')),
                      onTap: () => context.push('/lesson/$next'),
                    ),
                  ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.replay_circle_filled),
                    title: Text(context.t('reviewStart')),
                    subtitle: Text(
                      due > 0
                          ? context.t('reviewDue', {'n': '$due'})
                          : context.t('reviewNone'),
                    ),
                    onTap: () {
                      final lessonsToReview = _reviewLessons(app);
                      final rnd = Random();
                      final qs = [
                        for (final n in lessonsToReview)
                          ...lessonQuestions(n, rnd, count: 3),
                      ]..shuffle(rnd);
                      context.push(
                        '/quiz',
                        extra: QuizArgs('', qs.take(10).toList()),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                for (var n = 1; n <= lessonCount; n++)
                  _LessonTile(
                    n: n,
                    locked: !pro && n > IAPConfig.freeLessons,
                    best: app.lessonBest['L$n'],
                    done: app.lessonDone(n),
                    next: n == next,
                  ),
                const SizedBox(height: 8),
                Text(
                  context.t('readingNote'),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.n,
    required this.locked,
    required this.best,
    required this.done,
    this.next = false,
  });
  final int n;
  final bool locked;
  final int? best;
  final bool done;
  final bool next;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: next
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.gold, width: 2),
            )
          : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: done ? AppColors.success : AppColors.chipNeutral,
          foregroundColor: done ? Colors.white : AppColors.deep,
          child: done ? const Icon(Icons.check) : Text('$n'),
        ),
        title: Text(context.t('lesson${n}Title')),
        subtitle: Text(
          locked
              ? context.t('lockedPro')
              : next
              ? context.t('nextUp')
              : best == null
              ? context.t('lessonN', {'n': '$n'})
              : context.t('bestScore', {'p': '$best'}),
        ),
        trailing: locked ? const Icon(Icons.lock_outline) : null,
        onTap: () => context.push(locked ? '/paywall' : '/lesson/$n'),
      ),
    );
  }
}
