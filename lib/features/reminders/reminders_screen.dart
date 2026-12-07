import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/providers.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  String _filter = 'all';
  bool _showRomanUrdu = true;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final ctrl = ref.read(appControllerProvider.notifier);
    final filtered = data.reminders.where((r) {
      if (_filter == 'favourites') return r.isFavourite;
      if (_filter == 'all') return true;
      return r.category == _filter;
    }).toList();

    return AppScaffold(
      title: 'Islamic Reminders',
      backgroundAsset: 'assets/images/quran_rehal.jpg',
      actions: [
        TextButton(
          onPressed: () => setState(() => _showRomanUrdu = !_showRomanUrdu),
          child: Text(_showRomanUrdu ? 'Hide Urdu' : 'Roman Urdu'),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/images/quran_rehal.jpg',
                height: 115,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                _FilterChip(
                  label: 'Quran',
                  selected: _filter == 'quran',
                  onTap: () => setState(() => _filter = 'quran'),
                ),
                _FilterChip(
                  label: 'Hadith',
                  selected: _filter == 'hadith',
                  onTap: () => setState(() => _filter = 'hadith'),
                ),
                _FilterChip(
                  label: 'Motivational',
                  selected: _filter == 'motivational',
                  onTap: () => setState(() => _filter = 'motivational'),
                ),
                _FilterChip(
                  label: 'Favourites',
                  selected: _filter == 'favourites',
                  onTap: () => setState(() => _filter = 'favourites'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('No reminders in this category yet.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final r = filtered[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    r.isFavourite
                                        ? Icons.bookmark
                                        : Icons.bookmark_border,
                                    color: AppColors.champagneGold,
                                  ),
                                  onPressed: () =>
                                      ctrl.toggleReminderFavourite(r.id),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.share_outlined),
                                  onPressed: () {
                                    final shareText = [
                                      r.title,
                                      if (r.arabic != null) r.arabic!,
                                      r.english,
                                      '— ${r.reference}',
                                    ].join('\n\n');
                                    SharePlus.instance.share(
                                      ShareParams(text: shareText),
                                    );
                                  },
                                ),
                              ],
                            ),
                            if (r.arabic != null) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  r.arabic!,
                                  textDirection: TextDirection.rtl,
                                  style: AppTypography.arabic(fontSize: 21),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              r.english,
                              style: const TextStyle(height: 1.45),
                            ),
                            if (_showRomanUrdu && r.romanUrdu != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                r.romanUrdu!,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontStyle: FontStyle.italic),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Text(
                              r.reference,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: AppColors.champagneGold,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
