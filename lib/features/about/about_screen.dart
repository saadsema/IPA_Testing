import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/app_config.dart';
import '../../shared/widgets/aiya_logo.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'About Application',
      backgroundAsset: 'assets/images/mosque_evening.jpg',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                const AiyaLogo(size: 76),
                const SizedBox(height: 14),
                Text(
                  AppConfig.appName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version ${AppConfig.appVersion}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _InfoRow(
                  label: 'Application Name',
                  value: AppConfig.appName,
                ),
                const Divider(height: 22),
                const _InfoRow(
                  label: 'Organization',
                  value: AppConfig.attribution,
                ),
                const Divider(height: 22),
                const _InfoRow(label: 'Purpose', value: AppConfig.appPurpose),
                const Divider(height: 22),
                const Text(
                  'Developer Contact',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: () => launchUrl(
                    Uri.parse('mailto:${AppConfig.developerEmail}'),
                  ),
                  child: Text(
                    AppConfig.developerEmail,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppConfig.emailPurpose,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Privacy & Offline Guarantee',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '• No login, registration, or user accounts.\n'
                  '• No cloud backend, analytics, or personal data collection.\n'
                  '• Prayer timings, Fajr alarms, Salah logs, and reminders are stored 100% locally on your device.\n'
                  '• Location coordinates are used only to compute prayer timings locally.',
                  style: TextStyle(height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(value),
      ],
    );
  }
}
