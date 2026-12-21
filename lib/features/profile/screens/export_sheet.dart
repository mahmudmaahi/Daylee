import 'dart:convert';
import 'dart:io';
import '../../../core/security/app_lock_policy.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../data/repositories/money_repository.dart';
import '../../../data/services/export_service.dart';
import '../../../data/services/storage_service.dart';

/// Pick which cycles and which parts of the finances to export, then save
/// or share a PDF (or CSV). Closes itself when done.
Future<void> showExportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _ExportSheet(),
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet();

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  late final MoneyRepository _repo = Get.find<MoneyRepository>();
  late final ExportService _service = ExportService(_repo);
  late final List<String> _cycles = _service.availableCycles();
  late final Set<String> _selected = {_repo.currentMonthId};

  bool _allowance = true;
  bool _expenses = true;
  bool _savings = false;
  bool _pdf = true;
  bool _busy = false;

  ExportOptions get _options {
    final ids = _cycles.where(_selected.contains).toList();
    final first = StorageService.getString('first_name').trim();
    final last = StorageService.getString('last_name').trim();
    final shown = StorageService.getString('profile_display_name').trim();
    return ExportOptions(
      cycleIds: ids,
      includeAllowance: _allowance,
      includeExpenses: _expenses,
      includeSavings: _savings,
      title: _title,
      owner: shown.isNotEmpty ? shown : [first, last].where((e) => e.isNotEmpty).join(' '),
    );
  }

  String get _title {
    final parts = <String>[
      if (_allowance) 'Allowance',
      if (_expenses) 'Expenses',
      if (_savings) 'Savings',
    ];
    if (parts.isEmpty) return 'Statement';
    if (parts.length == 1) return '${parts.first} statement';
    return '${parts.sublist(0, parts.length - 1).join(', ')} & ${parts.last}';
  }

  bool get _ready =>
      _selected.isNotEmpty && (_allowance || _expenses || _savings) && !_busy;

  String get _fileName {
    final ids = _cycles.where(_selected.contains).toList()..sort();
    final range = ids.isEmpty
        ? 'export'
        : (ids.length == 1 ? ids.first : '${ids.first}_to_${ids.last}');
    return 'daylee_$range.${_pdf ? 'pdf' : 'csv'}';
  }

  Future<Uint8List> _build() async {
    final o = _options;
    if (_pdf) return _service.buildPdf(o);
    return Uint8List.fromList(utf8.encode(_service.buildCsv(o)));
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final bytes = await _build();
      AppLockPolicy.expectExternal();
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save statement',
        fileName: _fileName,
        type: FileType.custom,
        allowedExtensions: [_pdf ? 'pdf' : 'csv'],
        bytes: bytes,
      );
      if (!mounted) return;
      if (path != null) {
        Navigator.of(context).pop();
        Get.snackbar('Saved', '${_pdf ? 'PDF' : 'CSV'} statement saved.');
        return;
      }
    } catch (_) {
      Get.snackbar('Export failed', 'Could not create the file.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final bytes = await _build();
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, _fileName));
      await file.writeAsBytes(bytes, flush: true);
      AppLockPolicy.expectExternal();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'DayLee ${_options.title}',
        ),
      );
      if (mounted) Navigator.of(context).pop();
      return;
    } catch (_) {
      Get.snackbar('Share failed', 'Could not share the file.');
    }
    if (mounted) setState(() => _busy = false);
  }

  String _cycleLabel(String id) {
    final end = _repo.monthEndExclusiveFromId(id).subtract(const Duration(days: 1));
    return DateFormat(end.year == DateTime.now().year ? 'MMM' : 'MMM yyyy').format(end);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = _repo.currentMonthId;
    final canShare = !kIsWeb;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Export statement',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Choose the months and what to include. Leave savings out when you only want to show spending.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text('Months', style: theme.textTheme.titleSmall),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _selected
                      ..clear()
                      ..add(current);
                  }),
                  child: const Text('This month'),
                ),
                TextButton(
                  onPressed: () => setState(() => _selected.addAll(_cycles)),
                  child: const Text('All'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in _cycles)
                  FilterChip(
                    selected: _selected.contains(id),
                    label: Text(_cycleLabel(id) + (id == current ? ' (now)' : '')),
                    onSelected: (v) => setState(() {
                      if (v) {
                        _selected.add(id);
                      } else if (_selected.length > 1) {
                        _selected.remove(id);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Include', style: theme.textTheme.titleSmall),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _allowance,
              onChanged: (v) => setState(() => _allowance = v),
              title: const Text('Allowance & income'),
              subtitle: const Text('Money you received'),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _expenses,
              onChanged: (v) => setState(() => _expenses = v),
              title: const Text('Expenditure'),
              subtitle: const Text('Every expense with a category breakdown'),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _savings,
              onChanged: (v) => setState(() => _savings = v),
              title: const Text('Savings'),
              subtitle: const Text('Savings moves and what is saved per wallet'),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.picture_as_pdf_rounded),
                  label: Text('PDF'),
                ),
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.table_chart_rounded),
                  label: Text('CSV (sheet)'),
                ),
              ],
              selected: {_pdf},
              onSelectionChanged: (s) => setState(() => _pdf = s.first),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (_busy)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  if (canShare) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _ready ? _share : null,
                        icon: const Icon(Icons.ios_share_rounded),
                        label: const Text('Share'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _ready ? _save : null,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Save'),
                    ),
                  ),
                ],
              ),
            if (!_allowance && !_expenses && !_savings)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Switch on at least one thing to include.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
