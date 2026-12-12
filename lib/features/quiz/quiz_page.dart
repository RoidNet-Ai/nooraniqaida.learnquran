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
import '../../data/quiz.dart';

class QuizArgs {
  const QuizArgs(this.key, this.questions, {this.title = ''});
  final String key; // progress key, or '' to record nothing
  final List<Question> questions;
  final String title;
}

class QuizPage extends ConsumerStatefulWidget {
  const QuizPage({super.key, required this.args});
  final QuizArgs args;

  @override
  ConsumerState<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends ConsumerState<QuizPage> {
  int _i = 0;
  int _correct = 0;
  int? _picked;
  bool _finished = false;

  late List<Question> _qs = widget.args.questions;

  void _pick(int choice) {
    if (_picked != null) return;
    final q = _qs[_i];
    final ok = choice == q.answer;
    ref.read(appProvider.notifier).recordAnswer(q.id, ok);
    setState(() {
      _picked = choice;
      if (ok) _correct++;
    });
  }

  void _next() {
    if (_i + 1 < _qs.length) {
      setState(() {
        _i++;
        _picked = null;
      });
      return;
    }
    final percent = (100 * _correct / _qs.length).round();
    if (widget.args.key.isNotEmpty) {
      ref
          .read(appProvider.notifier)
          .finishQuiz(widget.args.key, percent, _correct);
    }
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_qs.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.t('nothingToPractice'))),
      );
    }
    return _finished ? _result(context) : _question(context);
  }

  Widget _question(BuildContext context) {
    final q = _qs[_i];
    final scheme = Theme.of(context).colorScheme;
    final scale = ref.watch(appProvider).arabicScale;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.t('questionOf', {'i': '${_i + 1}', 'n': '${_qs.length}'}),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (_i + (_picked == null ? 0 : 1)) / _qs.length,
                borderRadius: BorderRadius.circular(8),
                minHeight: 8,
              ),
              const SizedBox(height: 20),
              Text(
                context.t(q.promptKey),
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              Expanded(
                child: Center(
                  child: KindText(
                    q.prompt,
                    q.promptKind,
                    size: 56,
                    arabicScale: scale,
                  ),
                ),
              ),
              for (var c = 0; c < q.choices.length; c++) ...[
                _ChoiceButton(
                  choice: q.choices[c],
                  state: _picked == null
                      ? _S.idle
                      : c == q.answer
                      ? _S.right
                      : c == _picked
                      ? _S.wrong
                      : _S.idle,
                  onTap: () => _pick(c),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                height: 52,
                width: double.infinity,
                child: FilledButton(
                  onPressed: _picked == null ? null : _next,
                  child: Text(
                    context.t(_i + 1 < _qs.length ? 'next' : 'finish'),
                  ),
                ),
              ),
              if (_picked != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _picked == q.answer
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: _picked == q.answer
                            ? Colors.green
                            : scheme.error,
                      ),
                      const SizedBox(width: 8),
                      if (_picked != q.answer)
                        Text(
                          context.t('tryAgainLater'),
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      if (q.promptKind == Kind.arabic)
                        TextButton.icon(
                          onPressed: () => AudioService.instance
                              .playSpokenOrTts(promptSpoken(q.prompt)),
                          icon: const Icon(Icons.volume_up_outlined),
                          label: Text(context.t('listen')),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _result(BuildContext context) {
    final percent = (100 * _correct / _qs.length).round();
    final passed = percent >= 70;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('result'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                passed ? Icons.emoji_events : Icons.replay,
                size: 72,
                color: passed ? AppColors.gold : AppColors.seed,
              ),
              const SizedBox(height: 16),
              Text(
                '$_correct / ${_qs.length}',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                context.t(passed ? 'resultPass' : 'resultRetry'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () => context.pop(),
                child: Text(context.t('done')),
              ),
              TextButton(
                onPressed: () => setState(() {
                  // Fresh order and choice positions on retry, so the
                  // answers cannot be memorised by position.
                  final rnd = Random();
                  _qs = [
                    for (final q in widget.args.questions)
                      () {
                        final choices = [...q.choices]..shuffle(rnd);
                        return Question(
                          id: q.id,
                          promptKey: q.promptKey,
                          prompt: q.prompt,
                          promptKind: q.promptKind,
                          choices: choices,
                          answer: choices.indexWhere(
                            (c) => c.text == q.choices[q.answer].text,
                          ),
                          promptArgs: q.promptArgs,
                        );
                      }(),
                  ]..shuffle(rnd);
                  _i = 0;
                  _correct = 0;
                  _picked = null;
                  _finished = false;
                }),
                child: Text(context.t('again')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _S { idle, right, wrong }

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.choice,
    required this.state,
    required this.onTap,
  });
  final Choice choice;
  final _S state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (state) {
      _S.right => (const Color(0xFFD6F0DF), const Color(0xFF0B3D20)),
      _S.wrong => (const Color(0xFFFAD9D6), const Color(0xFF5C1410)),
      _S.idle => (scheme.surfaceContainerHigh, scheme.onSurface),
    };
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: KindText(choice.text, choice.kind, size: 30, color: fg),
        ),
      ),
    );
  }
}
