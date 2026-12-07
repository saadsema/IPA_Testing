import 'dart:math';
import '../../../models/alarm_settings.dart';

class MathQuestion {
  final String prompt;
  final int correctAnswer;
  final List<int> options;

  const MathQuestion({
    required this.prompt,
    required this.correctAnswer,
    required this.options,
  });
}

/// Generates local arithmetic questions without repeating the previous prompt.
class MathQuestionGenerator {
  final Random _rng;
  String? _lastPrompt;

  MathQuestionGenerator({Random? random}) : _rng = random ?? Random();

  MathQuestion next(MathDifficulty difficulty) {
    for (int attempt = 0; attempt < 8; attempt++) {
      final q = _generateOnce(difficulty);
      if (q.prompt != _lastPrompt) {
        _lastPrompt = q.prompt;
        return q;
      }
    }
    final fallback = _generateOnce(difficulty);
    _lastPrompt = fallback.prompt;
    return fallback;
  }

  MathQuestion _generateOnce(MathDifficulty difficulty) {
    final int a;
    final int b;
    final bool isAdd = _rng.nextBool();
    final String op = isAdd ? '+' : '-';

    if (difficulty == MathDifficulty.easy) {
      a = 4 + _rng.nextInt(15); // 4..18
      b = 2 + _rng.nextInt(12); // 2..13
    } else {
      a = 15 + _rng.nextInt(45); // 15..59
      b = 8 + _rng.nextInt(25); // 8..32
    }

    final int left = (!isAdd && b > a) ? b : a;
    final int right = (!isAdd && b > a) ? a : b;
    final int ans = isAdd ? left + right : left - right;

    final Set<int> opts = {ans};
    while (opts.length < 4) {
      final delta = (_rng.nextInt(9) - 4);
      final candidate = ans + (delta == 0 ? 5 : delta);
      if (candidate >= 0) {
        opts.add(candidate);
      }
    }

    final optionList = opts.toList()..shuffle(_rng);
    return MathQuestion(
      prompt: '$left $op $right = ?',
      correctAnswer: ans,
      options: optionList,
    );
  }
}
