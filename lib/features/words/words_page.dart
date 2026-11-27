import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/theme/app_theme.dart';
import '../../data/arabic.dart';
import '../../data/curriculum.dart';
import '../../data/quran_repo.dart';
import '../quiz/quiz_page.dart';

const int wordSetSize = 50;

int _pct(QuranRepo r) => (100 * r.coveredTokens / r.totalTokens).round();

class WordsPage extends StatelessWidget {
  const WordsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepo.instance;
    final sets = repo.frequent.length ~/ wordSetSize;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('wordsTitle'))),
      body: ValueListenableBuilder(
        valueListenable: PurchaseService.state,
        builder: (context, _, _) {
          final pro = PurchaseService.proUnlocked;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.translate),
                  title: Text(context.t('coreWords')),
                  subtitle: Text(
                    context.t('coreWordsSub', {'n': '${repo.vocab.length}'}),
                  ),
                  onTap: () => context.push('/words/core'),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.abc),
                  title: Text(context.t('msaTitle')),
                  subtitle: Text(context.t('msaSub')),
                  onTap: () => context.push('/words/msa'),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.t('freqSets'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                context.t('freqSetsSub', {
                  'n': '${repo.frequent.length}',
                  'p': '${_pct(repo)}',
                }),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < sets; i++)
                Card(
                  child: ListTile(
                    title: Text(
                      context.t('wordSetTitle', {
                        'a': '${i * wordSetSize + 1}',
                        'b': '${(i + 1) * wordSetSize}',
                      }),
                    ),
                    trailing: !pro && i >= IAPConfig.freeWordSets
                        ? const Icon(Icons.lock_outline)
                        : const Icon(Icons.chevron_right),
                    onTap: () => context.push(
                      !pro && i >= IAPConfig.freeWordSets
                          ? '/paywall'
                          : '/words/set/$i',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class CoreWordsPage extends ConsumerWidget {
  const CoreWordsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = QuranRepo.instance;
    final lang = context.lang;
    final pro = PurchaseService.proUnlocked;
    final visible = pro
        ? repo.vocab
        : repo.vocab.take(IAPConfig.freeVocab).toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.t('coreWords'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.t('glossNote'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.quiz),
            label: Text(context.t('meaningDrill')),
            onPressed: () => context.push(
              '/quiz',
              extra: QuizArgs('V', vocabQuestions(visible, lang, Random())),
            ),
          ),
          for (final e in visible)
            ListTile(
              title: Text(e.meaning(lang)),
              subtitle: Text(
                context.t('timesInQuran', {'n': '${e.word.count}'}),
              ),
              trailing: Text(
                e.word.text,
                textDirection: TextDirection.rtl,
                style: AppText.arabic(28),
              ),
            ),
          if (!pro)
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(context.t('lockedPro')),
              onTap: () => context.push('/paywall'),
            ),
        ],
      ),
    );
  }
}

class WordSetPage extends StatelessWidget {
  const WordSetPage({super.key, required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepo.instance;
    final words = repo.frequent.sublist(
      index * wordSetSize,
      (index + 1) * wordSetSize,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.t('wordSetTitle', {
            'a': '${index * wordSetSize + 1}',
            'b': '${(index + 1) * wordSetSize}',
          }),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.t('readableOnly'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.quiz),
            label: Text(context.t('readingDrill')),
            onPressed: () => context.push(
              '/quiz',
              extra: QuizArgs('', wordReadingQuestions(words, Random())),
            ),
          ),
          for (final w in words)
            Builder(
              builder: (context) {
                final u = segmentWord(w.text);
                return ListTile(
                  title: Text(
                    w.text,
                    textDirection: TextDirection.rtl,
                    style: AppText.arabic(30),
                  ),
                  subtitle: Text(
                    '${u == null ? '' : '${joinLat(u)}\n'}'
                    '${context.t('timesInQuran', {'n': '${w.count}'})}\n'
                    '${context.t('firstSeen', {'s': '${w.surah}', 'a': '${w.ayah}'})}',
                  ),
                  isThreeLine: true,
                );
              },
            ),
        ],
      ),
    );
  }
}
