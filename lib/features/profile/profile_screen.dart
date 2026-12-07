import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _aboutCtrl;
  bool _initialized = false;

  @override
  void dispose() {
    if (_initialized) {
      _nameCtrl.dispose();
      _aboutCtrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_initialized) {
      _nameCtrl = TextEditingController(text: data.profile.name);
      _aboutCtrl = TextEditingController(text: data.profile.aboutMe ?? '');
      _initialized = true;
    }

    final ctrl = ref.read(appControllerProvider.notifier);

    return AppScaffold(
      title: 'Local Profile',
      backgroundAsset: 'assets/images/stone_texture.jpg',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your profile is stored strictly on this device. No account or login is required.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Name (Optional)',
                    hintText: 'Enter your name',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _aboutCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'About Me (Optional)',
                    hintText: 'Personal Salah intention or note',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Profile created: ${DateFormat.yMMMd().format(data.profile.createdAt.toLocal())}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final about = _aboutCtrl.text.trim();
                      await ctrl.updateProfile(
                        data.profile.copyWith(
                          name: _nameCtrl.text.trim(),
                          aboutMe: about.isEmpty ? null : about,
                          clearAboutMe: about.isEmpty,
                        ),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profile saved locally.'),
                          ),
                        );
                      }
                    },
                    child: const Text('Save Profile'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      await ctrl.clearProfile();
                      _nameCtrl.clear();
                      _aboutCtrl.clear();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Profile cleared.')),
                        );
                      }
                    },
                    child: const Text('Clear Profile Information'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
