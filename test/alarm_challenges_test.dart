import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/app/theme/app_theme.dart';
import 'package:namaz_reminder/database/app_database.dart';
import 'package:namaz_reminder/database/app_repository.dart';
import 'package:namaz_reminder/features/alarm/alarm_challenge_screen.dart';
import 'package:namaz_reminder/features/alarm/challenges/math_question_generator.dart';
import 'package:namaz_reminder/features/alarm/challenges/shake_detector.dart';
import 'package:namaz_reminder/models/alarm_settings.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'AlarmSettings defaults to Normal Dismiss and persists challenge config in SQLite',
    () async {
      final defaults = AlarmSettings.defaults();
      expect(defaults.dismissalMethod, AlarmDismissalMethod.normal);
      expect(defaults.longPressSeconds, 5);
      expect(defaults.mathDifficulty, MathDifficulty.easy);
      expect(defaults.shakeCount, 3);

      final db = AppDatabase();
      await db.open(pathOverride: inMemoryDatabasePath);
      final repo = AppRepository(db);

      await repo.saveAlarmSettings(
        defaults.copyWith(
          dismissalMethod: AlarmDismissalMethod.longPress,
          longPressSeconds: 10,
          mathDifficulty: MathDifficulty.medium,
          shakeCount: 5,
        ),
      );

      final loaded = await repo.getAlarmSettings();
      expect(loaded.dismissalMethod, AlarmDismissalMethod.longPress);
      expect(loaded.longPressSeconds, 10);
      expect(loaded.mathDifficulty, MathDifficulty.medium);
      expect(loaded.shakeCount, 5);
      await db.close();
    },
  );

  test(
    'MathQuestionGenerator never repeats immediately and evaluates answers',
    () {
      final gen = MathQuestionGenerator();
      String? prev;
      for (int i = 0; i < 15; i++) {
        final q = gen.next(MathDifficulty.easy);
        expect(q.options.length, 4);
        expect(q.options.toSet().length, 4);
        expect(q.options.contains(q.correctAnswer), isTrue);
        if (prev != null) {
          expect(q.prompt, isNot(equals(prev)));
        }
        prev = q.prompt;
      }
    },
  );

  test('ShakeDetector ignores small movements and debounces rapid samples', () {
    final detector = ShakeDetector(requiredShakes: 3);
    // Tiny movement around 1g (9.81 m/s^2)
    expect(detector.addSample(0, 0, 10.2, timestampMs: 1000), isFalse);
    expect(detector.count, 0);

    // Valid shake 1
    expect(detector.addSample(18.0, 0, 9.8, timestampMs: 2000), isTrue);
    expect(detector.count, 1);

    // Within 450ms debounce -> ignored
    expect(detector.addSample(19.0, 0, 9.8, timestampMs: 2200), isFalse);
    expect(detector.count, 1);

    // Valid shakes 2 and 3
    expect(detector.addSample(19.0, 0, 9.8, timestampMs: 2600), isTrue);
    expect(detector.addSample(19.0, 0, 9.8, timestampMs: 3200), isTrue);
    expect(detector.isCompleted, isTrue);
  });

  testWidgets(
    'Tap Challenge prevents double-counting and dismisses on 5 unique taps',
    (tester) async {
      int dismissed = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: AlarmChallengeScreen(
            method: AlarmDismissalMethod.tap,
            fajrTimeText: '05:30 AM',
            snoozeMinutes: 10,
            longPressSeconds: 5,
            mathDifficulty: MathDifficulty.easy,
            shakeCount: 3,
            onDismissed: () async => dismissed++,
            onSnoozed: () async {},
          ),
        ),
      );

      // Tap target 0 twice -> still 1/5
      await tester.tap(find.byKey(const ValueKey('tap_target_0')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('tap_target_0')));
      await tester.pump();
      expect(find.text('Tap all 5 targets (1/5)'), findsOneWidget);
      expect(dismissed, 0);

      // Tap remaining targets 1..4
      for (int i = 1; i < 5; i++) {
        await tester.tap(find.byKey(ValueKey('tap_target_$i')));
        await tester.pump();
      }
      expect(dismissed, 1);
    },
  );

  testWidgets('Emergency Dismiss requires confirmation before dismissing', (
    tester,
  ) async {
    int dismissed = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: AlarmChallengeScreen(
          method: AlarmDismissalMethod.longPress,
          fajrTimeText: '05:30 AM',
          snoozeMinutes: 10,
          longPressSeconds: 5,
          mathDifficulty: MathDifficulty.easy,
          shakeCount: 3,
          onDismissed: () async => dismissed++,
          onSnoozed: () async {},
        ),
      ),
    );

    await tester.tap(find.text('Emergency Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('Emergency Dismiss?'), findsOneWidget);
    expect(dismissed, 0);

    await tester.tap(find.text('Turn Off Alarm'));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });
}
