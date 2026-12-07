import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../models/alarm_settings.dart';
import 'challenges/math_question_generator.dart';
import 'challenges/shake_detector.dart';

class AlarmChallengeScreen extends StatefulWidget {
  final AlarmDismissalMethod method;
  final String fajrTimeText;
  final int snoozeMinutes;
  final int longPressSeconds;
  final MathDifficulty mathDifficulty;
  final int shakeCount;
  final bool isPreview;
  final Future<void> Function() onDismissed;
  final Future<void> Function() onSnoozed;

  const AlarmChallengeScreen({
    super.key,
    required this.method,
    required this.fajrTimeText,
    required this.snoozeMinutes,
    required this.longPressSeconds,
    required this.mathDifficulty,
    required this.shakeCount,
    this.isPreview = false,
    required this.onDismissed,
    required this.onSnoozed,
  });

  @override
  State<AlarmChallengeScreen> createState() => _AlarmChallengeScreenState();
}

class _AlarmChallengeScreenState extends State<AlarmChallengeScreen>
    with WidgetsBindingObserver {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  bool _finishing = false;
  late AlarmDismissalMethod _activeMethod;

  @override
  void initState() {
    super.initState();
    _activeMethod = widget.method;
    WidgetsBinding.instance.addObserver(this);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _completeAndDismiss() async {
    if (_finishing) return;
    _finishing = true;
    HapticFeedback.heavyImpact();
    await widget.onDismissed();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleSnooze() async {
    if (_finishing) return;
    _finishing = true;
    await widget.onSnoozed();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _confirmEmergencyDismiss() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Emergency Dismiss?'),
        content: const Text(
          'This will bypass your selected wake-up challenge and turn off the Fajr alarm immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Return to Task'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Turn Off Alarm'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _completeAndDismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat.jm().format(_now);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.midnightTeal,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              children: [
                Text(
                  widget.isPreview
                      ? 'FAJR ALARM — CHALLENGE PREVIEW'
                      : 'FAJR WAKE-UP ALARM',
                  style: const TextStyle(
                    color: AppColors.champagneGold,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 10),
                Text(timeStr, style: AppTypography.heroCountdown()),
                if (widget.fajrTimeText.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Scheduled Fajr: ${widget.fajrTimeText}',
                    style: const TextStyle(
                      color: AppColors.mutedSage,
                      fontSize: 14,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.deepEmerald,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.champagneGold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    _activeMethod.label,
                    style: const TextStyle(
                      color: AppColors.lightIvoryText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                _buildChallengeBody(),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.lightIvoryText,
                          side: BorderSide(
                            color: AppColors.champagneGold.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        onPressed: _handleSnooze,
                        child: Text('Snooze (${widget.snoozeMinutes} min)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _confirmEmergencyDismiss,
                  child: const Text(
                    'Emergency Dismiss',
                    style: TextStyle(
                      color: AppColors.mutedSage,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChallengeBody() {
    switch (_activeMethod) {
      case AlarmDismissalMethod.normal:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _completeAndDismiss,
            child: const Text('Dismiss Alarm'),
          ),
        );
      case AlarmDismissalMethod.longPress:
        return _LongPressChallengeWidget(
          seconds: widget.longPressSeconds,
          onCompleted: _completeAndDismiss,
        );
      case AlarmDismissalMethod.tap:
        return _TapChallengeWidget(onCompleted: _completeAndDismiss);
      case AlarmDismissalMethod.swipe:
        return _SwipeChallengeWidget(onCompleted: _completeAndDismiss);
      case AlarmDismissalMethod.quickMath:
        return _QuickMathChallengeWidget(
          difficulty: widget.mathDifficulty,
          onCompleted: _completeAndDismiss,
        );
      case AlarmDismissalMethod.shake:
        return _ShakeChallengeWidget(
          requiredShakes: widget.shakeCount,
          onCompleted: _completeAndDismiss,
          onFallbackToLongPress: () =>
              setState(() => _activeMethod = AlarmDismissalMethod.longPress),
        );
    }
  }
}

class _LongPressChallengeWidget extends StatefulWidget {
  final int seconds;
  final VoidCallback onCompleted;

  const _LongPressChallengeWidget({
    required this.seconds,
    required this.onCompleted,
  });

  @override
  State<_LongPressChallengeWidget> createState() =>
      _LongPressChallengeWidgetState();
}

class _LongPressChallengeWidgetState extends State<_LongPressChallengeWidget>
    with WidgetsBindingObserver {
  Timer? _timer;
  int _elapsedMs = 0;
  bool _holding = false;

  int get _totalMs => widget.seconds * 1000;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _cancelHold();
    }
  }

  void _startHold() {
    if (_holding) return;
    _holding = true;
    HapticFeedback.selectionClick();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      if (!_holding || !mounted) {
        t.cancel();
        return;
      }
      setState(() => _elapsedMs += 50);
      if (_elapsedMs >= _totalMs) {
        t.cancel();
        _holding = false;
        widget.onCompleted();
      }
    });
  }

  void _cancelHold() {
    if (!_holding && _elapsedMs == 0) return;
    _holding = false;
    _timer?.cancel();
    if (mounted) {
      setState(() => _elapsedMs = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_elapsedMs / _totalMs).clamp(0.0, 1.0);
    final remaining = ((_totalMs - _elapsedMs) / 1000).ceil().clamp(
      0,
      widget.seconds,
    );

    return Column(
      children: [
        const Text(
          'Press and hold continuously to dismiss',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.lightIvoryText, fontSize: 16),
        ),
        const SizedBox(height: 24),
        Listener(
          onPointerDown: (_) => _startHold(),
          onPointerUp: (_) => _cancelHold(),
          onPointerCancel: (_) => _cancelHold(),
          child: SizedBox(
            width: 196,
            height: 196,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 196,
                  height: 196,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 10,
                    backgroundColor: AppColors.deepEmerald,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.champagneGold,
                    ),
                  ),
                ),
                Container(
                  width: 166,
                  height: 166,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _holding
                        ? AppColors.champagneGold.withValues(alpha: 0.25)
                        : AppColors.secondaryTeal,
                    border: Border.all(
                      color: AppColors.champagneGold,
                      width: 1.6,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${remaining}s',
                        style: AppTypography.tabularTime(
                          fontSize: 34,
                          color: AppColors.lightIvoryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _holding ? 'KEEP HOLDING' : 'HOLD',
                        style: const TextStyle(
                          color: AppColors.champagneGold,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TapChallengeWidget extends StatefulWidget {
  final VoidCallback onCompleted;

  const _TapChallengeWidget({required this.onCompleted});

  @override
  State<_TapChallengeWidget> createState() => _TapChallengeWidgetState();
}

class _TapChallengeWidgetState extends State<_TapChallengeWidget> {
  final Set<int> _tapped = {};

  void _onTapTarget(int index) {
    if (_tapped.contains(index)) return;
    HapticFeedback.lightImpact();
    setState(() => _tapped.add(index));
    if (_tapped.length >= 5) {
      widget.onCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Tap all 5 targets (${_tapped.length}/5)',
          style: const TextStyle(
            color: AppColors.lightIvoryText,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: List.generate(5, (i) {
            final done = _tapped.contains(i);
            return GestureDetector(
              key: ValueKey('tap_target_$i'),
              onTap: () => _onTapTarget(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? AppColors.champagneGold
                      : AppColors.secondaryTeal,
                  border: Border.all(
                    color: AppColors.champagneGold,
                    width: 1.6,
                  ),
                ),
                alignment: Alignment.center,
                child: done
                    ? const Icon(
                        Icons.check,
                        color: AppColors.midnightTeal,
                        size: 30,
                      )
                    : Text(
                        '${i + 1}',
                        style: AppTypography.tabularTime(
                          fontSize: 22,
                          color: AppColors.lightIvoryText,
                        ),
                      ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _SwipeChallengeWidget extends StatefulWidget {
  final VoidCallback onCompleted;

  const _SwipeChallengeWidget({required this.onCompleted});

  @override
  State<_SwipeChallengeWidget> createState() => _SwipeChallengeWidgetState();
}

class _SwipeChallengeWidgetState extends State<_SwipeChallengeWidget> {
  int _count = 0;

  void _handleDragEnd(DragEndDetails details) {
    final vx = details.primaryVelocity ?? 0;
    if (vx > 260) {
      HapticFeedback.mediumImpact();
      setState(() => _count++);
      if (_count >= 5) {
        widget.onCompleted();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Swipe right ($_count/5)',
          style: const TextStyle(
            color: AppColors.lightIvoryText,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        GestureDetector(
          onHorizontalDragEnd: _handleDragEnd,
          child: Container(
            width: double.infinity,
            height: 132,
            decoration: BoxDecoration(
              color: AppColors.secondaryTeal,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.champagneGold, width: 1.5),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.champagneGold,
                  size: 42,
                ),
                SizedBox(height: 8),
                Text(
                  'SWIPE RIGHT',
                  style: TextStyle(
                    color: AppColors.lightIvoryText,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickMathChallengeWidget extends StatefulWidget {
  final MathDifficulty difficulty;
  final VoidCallback onCompleted;

  const _QuickMathChallengeWidget({
    required this.difficulty,
    required this.onCompleted,
  });

  @override
  State<_QuickMathChallengeWidget> createState() =>
      _QuickMathChallengeWidgetState();
}

class _QuickMathChallengeWidgetState extends State<_QuickMathChallengeWidget> {
  late final MathQuestionGenerator _generator;
  late MathQuestion _question;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _generator = MathQuestionGenerator();
    _question = _generator.next(widget.difficulty);
  }

  void _selectAnswer(int answer) {
    if (answer == _question.correctAnswer) {
      widget.onCompleted();
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _errorText = 'Incorrect answer — try this one:';
        _question = _generator.next(widget.difficulty);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_errorText != null) ...[
          Text(
            _errorText!,
            style: const TextStyle(
              color: AppColors.errorLight,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          _question.prompt,
          style: AppTypography.tabularTime(
            fontSize: 36,
            color: AppColors.lightIvoryText,
          ),
        ),
        const SizedBox(height: 22),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.3,
          children: _question.options.map((opt) {
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondaryTeal,
                foregroundColor: AppColors.lightIvoryText,
                side: const BorderSide(color: AppColors.champagneGold),
              ),
              onPressed: () => _selectAnswer(opt),
              child: Text(
                '$opt',
                style: AppTypography.tabularTime(
                  fontSize: 22,
                  color: AppColors.lightIvoryText,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _ShakeChallengeWidget extends StatefulWidget {
  final int requiredShakes;
  final VoidCallback onCompleted;
  final VoidCallback onFallbackToLongPress;

  const _ShakeChallengeWidget({
    required this.requiredShakes,
    required this.onCompleted,
    required this.onFallbackToLongPress,
  });

  @override
  State<_ShakeChallengeWidget> createState() => _ShakeChallengeWidgetState();
}

class _ShakeChallengeWidgetState extends State<_ShakeChallengeWidget> {
  late final ShakeDetector _detector;
  StreamSubscription<AccelerometerEvent>? _sub;
  bool _sensorUnavailable = false;

  @override
  void initState() {
    super.initState();
    _detector = ShakeDetector(requiredShakes: widget.requiredShakes);
    try {
      _sub = accelerometerEventStream().listen(
        (event) {
          if (_detector.addSample(event.x, event.y, event.z)) {
            HapticFeedback.mediumImpact();
            if (mounted) setState(() {});
            if (_detector.isCompleted) {
              _sub?.cancel();
              widget.onCompleted();
            }
          }
        },
        onError: (_) {
          if (mounted) setState(() => _sensorUnavailable = true);
        },
      );
    } catch (_) {
      _sensorUnavailable = true;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_sensorUnavailable) {
      return Column(
        children: [
          const Icon(
            Icons.sensors_off,
            color: AppColors.champagneGold,
            size: 44,
          ),
          const SizedBox(height: 12),
          const Text(
            'Motion sensor unavailable on this device.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.lightIvoryText,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: widget.onFallbackToLongPress,
            child: const Text('Switch to Long Press Challenge'),
          ),
        ],
      );
    }

    final progress = (_detector.count / widget.requiredShakes).clamp(0.0, 1.0);
    return Column(
      children: [
        const Text(
          'Shake your phone firmly to dismiss',
          style: TextStyle(color: AppColors.lightIvoryText, fontSize: 16),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: 156,
          height: 156,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 156,
                height: 156,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 9,
                  backgroundColor: AppColors.deepEmerald,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.champagneGold,
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.vibration,
                    color: AppColors.champagneGold,
                    size: 32,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_detector.count}/${widget.requiredShakes}',
                    style: AppTypography.tabularTime(
                      fontSize: 26,
                      color: AppColors.lightIvoryText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
