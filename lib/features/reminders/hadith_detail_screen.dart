import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/providers.dart';
import '../../models/prayer_hadith.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';

class HadithDetailScreen extends ConsumerStatefulWidget {
  final PrayerHadith hadith;

  const HadithDetailScreen({super.key, required this.hadith});

  @override
  ConsumerState<HadithDetailScreen> createState() => _HadithDetailScreenState();
}

class _HadithDetailScreenState extends ConsumerState<HadithDetailScreen> {
  bool _showRomanUrdu = true;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    final isFav =
        data?.favouriteReminderIds.contains(widget.hadith.id) ?? false;
    final ctrl = ref.read(appControllerProvider.notifier);

    return AppScaffold(
      title: '${widget.hadith.prayer.displayName} Hadith',
      backgroundAsset: 'assets/images/quran_rehal.jpg',
      actions: [
        IconButton(
          tooltip: isFav ? 'Remove from favourites' : 'Save to favourites',
          icon: Icon(
            isFav ? Icons.bookmark : Icons.bookmark_border,
            color: AppColors.champagneGold,
          ),
          onPressed: () => ctrl.toggleReminderFavourite(widget.hadith.id),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _TagChip(
                      label: widget.hadith.prayer.displayName,
                      highlighted: true,
                    ),
                    _TagChip(label: widget.hadith.scopeLabel),
                    _TagChip(label: widget.hadith.authenticity),
                  ],
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    widget.hadith.arabic,
                    textDirection: TextDirection.rtl,
                    style: AppTypography.arabic(fontSize: 23),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.hadith.english,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(height: 1.55),
                ),
                if (widget.hadith.romanUrdu != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Roman Urdu',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _showRomanUrdu = !_showRomanUrdu),
                        child: Text(_showRomanUrdu ? 'Hide' : 'Show'),
                      ),
                    ],
                  ),
                  if (_showRomanUrdu)
                    Text(
                      widget.hadith.romanUrdu!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                        height: 1.45,
                      ),
                    ),
                ],
                const Divider(height: 28),
                _MetaLine(label: 'Narrator', value: widget.hadith.narrator),
                const SizedBox(height: 6),
                _MetaLine(label: 'Collection', value: widget.hadith.collection),
                const SizedBox(height: 6),
                _MetaLine(
                  label: 'Reference',
                  value: widget.hadith.reference,
                  gold: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final bool highlighted;

  const _TagChip({required this.label, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.champagneGold.withValues(alpha: 0.22)
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: highlighted ? AppColors.champagneGold : null,
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  final String label;
  final String value;
  final bool gold;

  const _MetaLine({
    required this.label,
    required this.value,
    this.gold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 88,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: gold ? AppColors.champagneGold : null,
            ),
          ),
        ),
      ],
    );
  }
}
