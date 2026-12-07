import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../models/islamic_reminder.dart';

class CityPickerSheet extends ConsumerStatefulWidget {
  const CityPickerSheet({super.key});

  static Future<CityLocation?> show(BuildContext context) {
    return showModalBottomSheet<CityLocation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const CityPickerSheet(),
    );
  }

  @override
  ConsumerState<CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends ConsumerState<CityPickerSheet> {
  Timer? _debounce;
  int _searchSeq = 0;
  List<CityLocation> _results = [];
  bool _loading = true;
  bool _searchingOnline = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final cities = await ref.read(locationServiceProvider).loadBundledCities();
    if (mounted) {
      setState(() {
        _results = cities;
        _loading = false;
      });
    }
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();

    if (trimmed.isEmpty) {
      _searchSeq++;
      _loadInitial();
      setState(() {
        _searchingOnline = false;
        _notice = null;
      });
      return;
    }

    // Immediate offline filter so UI feels instant
    ref.read(locationServiceProvider).searchOfflineCities(trimmed).then((
      offline,
    ) {
      if (mounted && _searchingOnline) {
        setState(() => _results = offline);
      }
    });

    if (trimmed.length < 2) {
      setState(() {
        _searchingOnline = false;
        _notice = null;
      });
      return;
    }

    setState(() {
      _searchingOnline = true;
      _notice = null;
    });

    final seq = ++_searchSeq;
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final res = await ref
          .read(locationServiceProvider)
          .searchLocations(trimmed);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _results = res.results;
        _searchingOnline = false;
        _notice = res.noticeMessage;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Text(
                'Search City or Town',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: InputDecoration(
                  hintText: 'e.g. Valsad, Gujarat or Surat, India',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchingOnline
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
                onChanged: _onQueryChanged,
              ),
              if (_notice != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _notice!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _results.isEmpty
                    ? Center(
                        child: Text(
                          _searchingOnline
                              ? 'Searching locations...'
                              : 'No matching city or town found.',
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final city = _results[index];
                          return ListTile(
                            title: Text(
                              city.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${city.regionSubtitle} • ${city.timezone}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).pop(city),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
