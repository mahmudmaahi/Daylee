import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/services/memory_category_service.dart';
import '../../../data/services/memory_media_service.dart';
import '../../../data/services/voice_note_service.dart';
import '../controllers/memories_controller.dart';
import '../controllers/memory_voice_cleanup.dart';
import '../models/memory_item.dart';
import '../widgets/memory_location_field.dart';
import '../widgets/memory_media.dart';
import '../widgets/memory_voice_field.dart';

/// Opens the create/edit sheet. Pass [edit] to edit an existing memory.
Future<void> showMemoryEditor(BuildContext context, {MemoryItem? edit}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _MemoryEditor(edit: edit),
  );
}

class _MemoryEditor extends StatefulWidget {
  const _MemoryEditor({this.edit});
  final MemoryItem? edit;

  @override
  State<_MemoryEditor> createState() => _MemoryEditorState();
}

class _MemoryEditorState extends State<_MemoryEditor> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _tagInput = TextEditingController();
  MemoriesController get _c => Get.find<MemoriesController>();

  late DateTime _moment;
  late String _category;
  late List<MemoryMedia> _media;
  double? _lat;
  double? _lon;
  String _place = '';
  late List<String> _tags;
  int? _rating;
  String? _voice;
  bool _favorite = false;

  // Voice-note file lifecycle: never delete the persisted original until a
  // save actually drops its reference; clean up session recordings on cancel.
  String? _originalVoice;
  final Set<String> _recordedVoice = {};
  bool _saved = false;

  // Media files follow the same rule: files imported while editing are only
  // deleted once a save drops them, or on cancel (they were never persisted).
  final Set<String> _originalMedia = {};
  final Set<String> _importedMedia = {};

  bool get _editing => widget.edit != null;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    _moment = e?.moment ?? DateTime.now();
    _category = e?.category ?? 'others';
    _media = [...?e?.media];
    _originalMedia.addAll(_media.map((m) => m.fileName));
    _lat = e?.lat;
    _lon = e?.lon;
    _place = e?.place ?? '';
    _tags = [...?e?.tags];
    _rating = e?.rating;
    _voice = e?.voicePath;
    _originalVoice = e?.voicePath;
    _favorite = e?.favorite ?? false;
    _title.text = e?.title ?? '';
    _desc.text = e?.description ?? '';
  }

  @override
  void dispose() {
    // Cancelled without saving: drop only this session's recordings/imports;
    // never the persisted originals (the box still points at them).
    if (!_saved) {
      for (final f in MemoryVoiceCleanup.onCancel(
          original: _originalVoice, recorded: _recordedVoice)) {
        VoiceNoteService.deleteFile(f);
      }
      MemoryMediaService.deleteNames(_importedMedia.difference(_originalMedia));
    }
    _title.dispose();
    _desc.dispose();
    _tagInput.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _title.text.trim().isNotEmpty || _media.isNotEmpty;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _moment,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null) return;
    setState(() => _moment =
        DateTime(d.year, d.month, d.day, _moment.hour, _moment.minute));
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_moment));
    if (t == null) return;
    setState(() => _moment =
        DateTime(_moment.year, _moment.month, _moment.day, t.hour, t.minute));
  }

  void _addTag() {
    final t = _tagInput.text.trim();
    if (t.isEmpty) return;
    if (!_tags.contains(t)) setState(() => _tags.add(t));
    _tagInput.clear();
  }

  // A new recording or a clear. No file is touched here — deletion is
  // deferred to [_save] (on success) or [dispose] (on cancel).
  void _onVoiceChanged(String? name) {
    if (name != null && name != _originalVoice) _recordedVoice.add(name);
    setState(() => _voice = name);
  }

  // Track files imported this session so they can be cleaned up later; the
  // picker has already copied them into the app folder.
  void _onMediaChanged(List<MemoryMedia> media) {
    for (final m in media) {
      if (!_originalMedia.contains(m.fileName)) _importedMedia.add(m.fileName);
    }
    setState(() => _media = [...media]);
  }

  Future<void> _newCategory() async {
    final created = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _NewCategorySheet(),
    );
    if (created != null && mounted) setState(() => _category = created);
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final title = _title.text.trim().isEmpty
        ? 'Memory · ${DateFormat('d MMM').format(_moment)}'
        : _title.text.trim();
    if (_editing) {
      await _c.updateItem(widget.edit!.copyWith(
        title: title,
        momentMs: _moment.millisecondsSinceEpoch,
        category: _category,
        media: _media,
        lat: _lat,
        lon: _lon,
        place: _place,
        description: _desc.text.trim(),
        tags: _tags,
        rating: _rating,
        voicePath: _voice,
        favorite: _favorite,
      ));
    } else {
      await _c.add(
        title: title,
        moment: _moment,
        category: _category,
        media: _media,
        lat: _lat,
        lon: _lon,
        place: _place,
        description: _desc.text.trim(),
        tags: _tags,
        rating: _rating,
        voicePath: _voice,
        favorite: _favorite,
      );
    }
    // The box write succeeded; now it is safe to delete superseded files.
    _saved = true;
    for (final f in MemoryVoiceCleanup.onSave(
        original: _originalVoice, current: _voice, recorded: _recordedVoice)) {
      await VoiceNoteService.deleteFile(f);
    }
    // Any media no longer referenced (removed originals + abandoned imports).
    final kept = _media.map((m) => m.fileName).toSet();
    await MemoryMediaService.deleteNames(
        {..._originalMedia, ..._importedMedia}.difference(kept));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cats = MemoryCategoryService.all();
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.97,
      expand: false,
      builder: (context, scroll) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: AppColors.ink.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(_editing ? 'Edit memory' : 'New memory',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                IconButton(
                  tooltip: _favorite ? 'Unfavorite' : 'Favorite',
                  icon: Icon(
                      _favorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _favorite ? AppColors.accentPink : null),
                  onPressed: () => setState(() => _favorite = !_favorite),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                MemoryMediaPickerField(
                  media: _media,
                  onChanged: _onMediaChanged,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Title', hintText: 'What happened?'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _PickRow(
                        icon: Icons.event_rounded,
                        label: DateFormat('EEE, d MMM yyyy').format(_moment),
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PickRow(
                        icon: Icons.schedule_rounded,
                        label: TimeOfDay.fromDateTime(_moment).format(context),
                        onTap: _pickTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _label(theme, 'Category'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in cats)
                      ChoiceChip(
                        avatar: Icon(MemoryCategoryService.icon(c),
                            size: 18,
                            color: _category == c
                                ? Colors.white
                                : AppColors.inkSoft),
                        label: Text(MemoryCategoryService.label(c)),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New'),
                      onPressed: _newCategory,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _label(theme, 'Location'),
                const SizedBox(height: 8),
                MemoryLocationField(
                  lat: _lat,
                  lon: _lon,
                  place: _place,
                  onChanged: (lat, lon, place) => setState(() {
                    _lat = lat;
                    _lon = lon;
                    _place = place;
                  }),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _desc,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 4,
                  minLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'A few words to remember it by',
                      alignLabelWithHint: true),
                ),
                const SizedBox(height: 18),
                _label(theme, 'Tags'),
                const SizedBox(height: 8),
                if (_tags.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in _tags)
                        Chip(
                          label: Text(t),
                          onDeleted: () => setState(() => _tags.remove(t)),
                        ),
                    ],
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: _tagInput,
                  decoration: InputDecoration(
                    hintText: 'Add a tag',
                    suffixIcon: IconButton(
                        icon: const Icon(Icons.add_rounded), onPressed: _addTag),
                  ),
                  onSubmitted: (_) => _addTag(),
                ),
                const SizedBox(height: 18),
                _label(theme, 'Rating'),
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          (_rating ?? 0) >= i
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: AppColors.accentPink,
                        ),
                        onPressed: () => setState(
                            () => _rating = (_rating == i) ? null : i),
                      ),
                    if (_rating != null)
                      TextButton(
                        onPressed: () => setState(() => _rating = null),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _label(theme, 'Voice note'),
                const SizedBox(height: 8),
                MemoryVoiceField(
                  fileName: _voice,
                  onChanged: _onVoiceChanged,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _canSave ? _save : null,
                    child: Text(_editing ? 'Save changes' : 'Save memory'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(ThemeData theme, String text) => Text(text,
      style: theme.textTheme.labelLarge
          ?.copyWith(color: AppColors.inkSoft, fontWeight: FontWeight.w700));
}

class _PickRow extends StatelessWidget {
  const _PickRow(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.ink.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.ink.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.inkSoft),
            const SizedBox(width: 8),
            Expanded(
                child: Text(label,
                    maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

/// Create a custom category: a name and an icon from the curated set.
class _NewCategorySheet extends StatefulWidget {
  const _NewCategorySheet();

  @override
  State<_NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends State<_NewCategorySheet> {
  final _name = TextEditingController();
  String _icon = 'star';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = await MemoryCategoryService.addCustom(_name.text, _icon);
    if (mounted) Navigator.pop(context, key);
  }

  @override
  Widget build(BuildContext context) {
    final icons = MemoryCategoryService.icons;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 4, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('New category',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final entry in icons.entries)
                GestureDetector(
                  onTap: () => setState(() => _icon = entry.key),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _icon == entry.key
                          ? AppColors.ink
                          : AppColors.ink.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(entry.value,
                        color:
                            _icon == entry.key ? Colors.white : AppColors.inkSoft),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _name.text.trim().isEmpty ? null : _save,
              child: const Text('Add category'),
            ),
          ),
        ],
      ),
    );
  }
}
