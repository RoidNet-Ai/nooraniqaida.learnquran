import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../data/arabic.dart';
import '../../data/curriculum.dart';
import '../quiz/quiz_page.dart';

class LessonPage extends ConsumerWidget {
  const LessonPage({super.key, required this.n});
  final int n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lesson = lessons[n - 1];
    final app = ref.watch(appProvider);
    final scheme = Theme.of(context).colorScheme;
    final items = lessonItems(n);
    final cards = ruleCards(n);
    return Scaffold(
      appBar: AppBar(title: Text(context.t(lesson.titleKey))),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              sliver: SliverToBoxAdapter(
                child: Card(
                  color: AppColors.goldTint(Theme.of(context).brightness),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      context.t(lesson.noteKey),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
              ),
            ),
            if (cards.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: cards.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _RuleCardView(card: cards[i]),
                ),
              )
            else if (items.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: lesson.n == 2 || lesson.n == 13
                        ? 150
                        : 104,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: lesson.n == 2 || lesson.n == 13
                        ? 1.1
                        : 0.7,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return ReadTile(
                      arabic: it.arabic,
                      lat: app.showLatin ? it.lat : '',
                      label: lesson.n == 1 ? it.label : '',
                      size: lesson.n == 2 || lesson.n == 13 ? 28 : 32,
                      onTap: lesson.n == 1
                          ? () => AudioService.instance.speakLetter(
                              letters[i].nameAr,
                            )
                          : null,
                    );
                  },
                ),
              ),
            if (n == 17)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/read'),
                    icon: const Icon(Icons.menu_book),
                    label: Text(context.t('openSurahs')),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (app.lessonBest['L$n'] != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          context.t('bestScore', {
                            'p': '${app.lessonBest['L$n']}',
                          }),
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.quiz),
                        label: Text(context.t('practice')),
                        onPressed: () => context.push(
                          '/quiz',
                          extra: QuizArgs('L$n', lessonQuestions(n, Random())),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleCardView extends StatelessWidget {
  const _RuleCardView({required this.card});
  final RuleCard card;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.t(card.titleKey),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(context.t(card.bodyKey)),
            if (card.letters.isNotEmpty) ...[
              const SizedBox(height: 8),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Wrap(
                  spacing: 10,
                  children: [
                    for (final ch in card.letters.split(''))
                      Text(ch, style: AppText.arabic(30)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
