import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets.dart';
import '../../data/arabic.dart';
import '../../data/curriculum.dart';
import '../quiz/quiz_page.dart';

class AlphabetPage extends ConsumerWidget {
  const AlphabetPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('alphabetTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 100,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.66,
            ),
            itemCount: letters.length,
            itemBuilder: (_, i) => ReadTile(
              arabic: letters[i].ch,
              label: letters[i].nameLat,
              size: 34,
              onTap: () => _detail(context, letters[i]),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.quiz),
            label: Text(context.t('allLettersQuiz')),
            onPressed: () => context.push(
              '/quiz',
              extra: QuizArgs('A', lessonQuestions(1, Random(), count: 15)),
            ),
          ),
        ],
      ),
    );
  }

  void _detail(BuildContext context, Letter l) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _LetterSheet(letter: l),
    );
  }
}

class _LetterSheet extends StatelessWidget {
  const _LetterSheet({required this.letter});
  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final forms = [
      ('formIsolated', letter.isolated),
      ('formInitial', letter.initial),
      ('formMedial', letter.medial),
      ('formFinal', letter.finalForm),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(letter.ch, style: AppText.arabic(90)),
            Text(letter.nameAr, style: AppText.arabic(26)),
            Text(
              '${context.t('letterNameIs', {'n': letter.nameLat})}   ${context.t('letterSound', {'s': letter.sound})}',
              style: AppText.latin(15),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final f in forms)
                  Expanded(
                    child: Column(
                      children: [
                        Text(f.$2, style: AppText.arabic(34)),
                        Text(
                          context.t(f.$1),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              context.t(letter.joinsLeft ? 'connectsYes' : 'connectsNo'),
              textAlign: TextAlign.center,
            ),
            if (letter.hint) ...[
              const SizedBox(height: 10),
              Text(
                context.t('hint_${letter.id}'),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.volume_up),
                  label: Text(context.t('tapToHear')),
                  onPressed: () async {
                    final ok = await AudioService.instance.letterAudioAvailable;
                    if (!context.mounted) return;
                    if (!ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(context.t('noArabicVoice'))),
                      );
                      return;
                    }
                    await AudioService.instance.speakLetter(letter.nameAr);
                  },
                ),
                FilledButton.icon(
                  icon: const Icon(Icons.quiz),
                  label: Text(context.t('letterQuiz')),
                  onPressed: () {
                    final qs = letterQuestions(letter, Random());
                    Navigator.of(context).pop();
                    context.push('/quiz', extra: QuizArgs('', qs));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
