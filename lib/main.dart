import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app_config.dart';
import 'app/main_shell.dart';
import 'app/theme/app_theme.dart';
import 'core/providers.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/onboarding/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: NamazReminderApp()));
}

class NamazReminderApp extends ConsumerWidget {
  const NamazReminderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(appControllerProvider);
    final themeMode = asyncState.valueOrNull?.themeMode ?? ThemeMode.system;

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: asyncState.when(
        loading: () => const SplashScreen(),
        error: (err, _) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Unable to initialize local data: $err'),
            ),
          ),
        ),
        data: (data) => data.onboardingCompleted
            ? const MainShell()
            : const OnboardingScreen(),
      ),
    );
  }
}
