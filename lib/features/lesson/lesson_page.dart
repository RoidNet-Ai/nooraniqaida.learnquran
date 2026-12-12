import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../data/curriculum.dart';
import '../quiz/quiz_page.dart';

class LessonPage extends ConsumerStatefulWidget {
  const LessonPage({super.key, required this.n});
  final int n;

  @override
  ConsumerState<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends ConsumerState<LessonPage> {
  int get n => widget.n;

  /// Index of the tile playing now (drill grid), or null.
  int? _playing;
  bool _playingAll = false;

  /// Bumped by every new audio request (and by stopping play-all), so a
  /// superseded request resolving late cannot clear the current tile's
  /// highlight or report an error for a clip the user already replaced.
  int _audioRequest = 0;

  @override
  void dispose() {
    AudioService.instance.stop();
    super.dispose();
  }

  Future<void> _tapItem(List<DrillItem> items, int i) async {
    final request = ++_audioRequest;
    setState(() {
      _playing = i;
      _playingAll = false;
    });
    final outcome = await AudioService.instance.playLessonItem(
      items[i].spoken,
    );
    if (!mounted || request != _audioRequest) return;
    if (_playing == i) setState(() => _playing = null);
    if (outcome == AudioOutcome.failed) _audioFailed();
  }

  Future<void> _playAll(List<DrillItem> items) async {
    if (_playingAll) {
      _audioRequest++;
      await AudioService.instance.stop();
      if (mounted) {
        setState(() {
          _playingAll = false;
          _playing = null;
        });
      }
      return;
    }
    final request = ++_audioRequest;
    setState(() => _playingAll = true);
    final outcome = await AudioService.instance.playLessonSequence(
      [for (final i in items) i.spoken],
      onItem: (i) {
        if (mounted && request == _audioRequest) {
          setState(() => _playing = i);
        }
      },
    );
    if (!mounted || request != _audioRequest) return;
    setState(() {
      _playingAll = false;
      _playing = null;
    });
    if (outcome == AudioOutcome.failed) _audioFailed();
  }

  void _audioFailed() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.t('audioFailOffline'))));
  }

  @override
  Widget build(BuildContext context) {
    final lesson = lessons[n - 1];
    final app = ref.watch(appProvider);
    final scheme = Theme.of(context).colorScheme;
    final items = lessonItems(n);
    final cards = ruleCards(n);
    final wide = lesson.n == 2 || lesson.n == 13 || lesson.n == 17;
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.t(lesson.noteKey),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.volume_up_outlined,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(child: Text(context.t('tapHint'))),
                            if (items.isNotEmpty)
                              TextButton.icon(
                                onPressed: () => _playAll(items),
                                icon: Icon(
                                  _playingAll ? Icons.stop : Icons.play_arrow,
                                ),
                                label: Text(
                                  context.t(
                                    _playingAll ? 'stopAudio' : 'playAll',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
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
            else if (items.isNotEmpty && n >= 30 && n <= 33)
              // Whole-ayah lessons: full-width rows, ayahs do not fit tiles.
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return Card(
                      color: _playing == i
                          ? scheme.primaryContainer
                          : null,
                      child: InkWell(
                        onTap: () => _tapItem(items, i),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Directionality(
                                textDirection: TextDirection.rtl,
                                child: Text(
                                  it.arabic,
                                  style: AppText.arabic(
                                    28 * app.arabicScale,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    _playing == i
                                        ? Icons.volume_up
                                        : Icons.volume_up_outlined,
                                    size: 18,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(it.label),
                                  if (app.showLatin) ...[
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(it.lat)),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              )
            else if (items.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                // The grid is Arabic content: it reads right to left in
                // every UI language, like the mushaf.
                sliver: Directionality(
                  textDirection: TextDirection.rtl,
                  child: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: wide ? 150 : 104,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: wide ? 1.05 : 0.68,
                    ),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final it = items[i];
                      return ReadTile(
                        arabic: it.arabic,
                        lat: app.showLatin ? it.lat : '',
                        label: lesson.n == 2 ? it.label : '',
                        size: (wide ? 28 : 32) * app.arabicScale,
                        playing: _playing == i,
                        onTap: () => _tapItem(items, i),
                      );
                    },
                  ),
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

class _RuleCardView extends StatefulWidget {
  const _RuleCardView({required this.card});
  final RuleCard card;

  @override
  State<_RuleCardView> createState() => _RuleCardViewState();
}

class _RuleCardViewState extends State<_RuleCardView> {
  int? _playingExample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = widget.card;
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
            if (card.examples.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < card.examples.length; i++)
                    ActionChip(
                      avatar: Icon(
                        _playingExample == i
                            ? Icons.volume_up
                            : Icons.volume_up_outlined,
                        size: 18,
                      ),
                      label: Text(
                        '${card.examples[i].arabic}  ·  ${card.examples[i].lat}',
                        style: const TextStyle(fontSize: 16),
                      ),
                      onPressed: () async {
                        setState(() => _playingExample = i);
                        await AudioService.instance.playLessonItem(
                          card.examples[i].spoken,
                        );
                        if (mounted && _playingExample == i) {
                          setState(() => _playingExample = null);
                        }
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
