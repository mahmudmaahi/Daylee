import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/services/location_service.dart';
import '../../../data/services/place_search_service.dart';

/// Lets a memory be tagged with a place: capture the current GPS fix, or
/// search by name. Reports (lat, lon, place) up via [onChanged]; a cleared
/// location reports (null, null, '').
class MemoryLocationField extends StatefulWidget {
  const MemoryLocationField({
    super.key,
    required this.lat,
    required this.lon,
    required this.place,
    required this.onChanged,
  });

  final double? lat;
  final double? lon;
  final String place;
  final void Function(double? lat, double? lon, String place) onChanged;

  @override
  State<MemoryLocationField> createState() => _MemoryLocationFieldState();
}

class _MemoryLocationFieldState extends State<MemoryLocationField> {
  bool _busy = false;

  bool get _hasLocation => widget.lat != null && widget.lon != null;

  Future<void> _useCurrent() async {
    setState(() => _busy = true);
    final fix = await LocationService.oneShotFix();
    if (fix == null) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not get your location')));
      }
      return;
    }
    final place = await LocationService.describe(fix.latitude, fix.longitude);
    if (!mounted) return;
    setState(() => _busy = false);
    widget.onChanged(fix.latitude, fix.longitude, place);
  }

  Future<void> _search() async {
    final hit = await showModalBottomSheet<PlaceHit>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _PlaceSearchSheet(),
    );
    if (hit != null) widget.onChanged(hit.lat, hit.lon, hit.name);
  }

  void _clear() => widget.onChanged(null, null, '');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_hasLocation) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.sage.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.place_rounded, size: 20, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.place.isNotEmpty
                    ? widget.place
                    : '${widget.lat!.toStringAsFixed(4)}, ${widget.lon!.toStringAsFixed(4)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            IconButton(
              tooltip: 'Remove location',
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: _clear,
            ),
          ],
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _useCurrent,
            icon: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location_rounded, size: 18),
            label: const Text('Use current'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _search,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: const Text('Search'),
          ),
        ),
      ],
    );
  }
}

class _PlaceSearchSheet extends StatefulWidget {
  const _PlaceSearchSheet();

  @override
  State<_PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends State<_PlaceSearchSheet> {
  final _input = TextEditingController();
  List<PlaceHit> _results = const [];
  bool _searching = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final q = _input.text.trim();
    if (q.isEmpty) return;
    setState(() => _searching = true);
    final hits = await PlaceSearchService.search(q);
    if (!mounted) return;
    setState(() {
      _results = hits;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 4, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _input,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search a place',
              suffixIcon: IconButton(
                  icon: const Icon(Icons.search_rounded), onPressed: _run),
            ),
            onSubmitted: (_) => _run(),
          ),
          const SizedBox(height: 10),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.5),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _results.length,
                itemBuilder: (_, i) {
                  final r = _results[i];
                  return ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(r.name,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.pop(context, r),
                  );
                },
              ),
            ),
          if (!_searching && _results.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Type a place and search',
                  style: TextStyle(color: AppColors.inkSoft)),
            ),
        ],
      ),
    );
  }
}
