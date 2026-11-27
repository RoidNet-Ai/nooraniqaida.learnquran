import 'dart:math';

/// How a prompt or a choice is drawn.
enum Kind { arabic, latin, text, key }

class Choice {
  const Choice(this.text, this.kind);
  final String text;
  final Kind kind;
}

class Question {
  const Question({
    required this.id,
    required this.promptKey,
    required this.prompt,
    required this.promptKind,
    required this.choices,
    required this.answer,
    this.promptArgs = const {},
  });

  /// Stable id, used by spaced review.
  final String id;

  /// Instruction string key.
  final String promptKey;
  final String prompt;
  final Kind promptKind;
  final List<Choice> choices;
  final int answer;
  final Map<String, String> promptArgs;
}

/// Builds a multiple-choice question: the correct choice plus up to
/// [n] - 1 distinct distractors taken from [pool], in random order.
Question mcq({
  required String id,
  required String promptKey,
  required String prompt,
  required Kind promptKind,
  required Choice correct,
  required List<Choice> pool,
  required Random rnd,
  int n = 4,
}) {
  final seen = <String>{correct.text};
  final others = <Choice>[];
  final shuffled = [...pool]..shuffle(rnd);
  for (final c in shuffled) {
    if (seen.add(c.text)) others.add(c);
    if (others.length == n - 1) break;
  }
  final all = [correct, ...others]..shuffle(rnd);
  return Question(
    id: id,
    promptKey: promptKey,
    prompt: prompt,
    promptKind: promptKind,
    choices: all,
    answer: all.indexWhere((c) => c.text == correct.text),
  );
}
