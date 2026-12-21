import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/security/app_lock_policy.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/currency_helper.dart';
import '../controllers/wishlist_controller.dart';
import '../models/wish_item.dart';
import 'wish_media_widgets.dart';

/// Opens the add / edit sheet. Closes itself on save, like every other sheet.
Future<void> showWishEditor(
  BuildContext context, {
  WishItem? edit,
  String? parentId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _WishEditor(edit: edit, parentId: parentId),
  );
}

class _WishEditor extends StatefulWidget {
  const _WishEditor({this.edit, this.parentId});

  final WishItem? edit;

  /// When set, a new wish is saved as a part of this one.
  final String? parentId;

  @override
  State<_WishEditor> createState() => _WishEditorState();
}

class _WishEditorState extends State<_WishEditor> {
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _link = TextEditingController();
  final _note = TextEditingController();
  final _picker = ImagePicker();
  late final WishlistController _c;

  WishTier _tier = WishTier.want;
  DateTime? _target;
  final _media = <WishMedia>[];
  final _newMedia = <WishMedia>[]; // imported during this edit
  bool _fetching = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _c = Get.find<WishlistController>();
    final e = widget.edit;
    if (e != null) {
      _title.text = e.title;
      _price.text = CurrencyHelper.input(e.price);
      _link.text = e.link;
      _note.text = e.note;
      _tier = e.tier;
      _target = e.targetDate;
      _media.addAll(e.media);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _link.dispose();
    _note.dispose();
    super.dispose();
  }

  void _adopt(WishMedia? m, {bool first = false}) {
    if (m == null) return;
    if (first) {
      _media.insert(0, m);
    } else {
      _media.add(m);
    }
    _newMedia.add(m);
  }

  Future<void> _addPhotos() async {
    AppLockPolicy.expectExternal();
    final picked = await _picker.pickMultiImage(imageQuality: 85, maxWidth: 1800);
    for (final f in picked) {
      _adopt(await _c.importMedia(f.path, isVideo: false));
    }
    if (mounted) setState(() {});
  }

  Future<void> _takePhoto() async {
    AppLockPolicy.expectExternal();
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 1800,
    );
    if (f == null) return;
    _adopt(await _c.importMedia(f.path, isVideo: false));
    if (mounted) setState(() {});
  }

  Future<void> _addVideo() async {
    AppLockPolicy.expectExternal();
    final f = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 3),
    );
    if (f == null) return;
    _adopt(await _c.importMedia(f.path, isVideo: true));
    if (mounted) setState(() {});
  }

  Future<void> _fetchLink() async {
    final url = _link.text.trim();
    if (url.isEmpty) return;
    setState(() => _fetching = true);
    final preview = await _c.previewLink(url);
    if (!mounted) return;
    if (preview.isEmpty) {
      setState(() => _fetching = false);
      Get.snackbar(
        'Link',
        'Could not read that page. You can still fill it in by hand.',
      );
      return;
    }
    if (_title.text.trim().isEmpty && preview.title.isNotEmpty) {
      _title.text = preview.title;
    }
    if (CurrencyHelper.parse(_price.text) <= 0 && preview.price != null) {
      _price.text = CurrencyHelper.input(preview.price!);
    }
    if (preview.imageUrl.isNotEmpty) {
      _adopt(await _c.downloadImage(preview.imageUrl), first: true);
    }
    if (mounted) setState(() => _fetching = false);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      Get.snackbar('Check this', 'Give your wish a name.');
      return;
    }
    setState(() => _saving = true);
    final price = CurrencyHelper.parse(_price.text);
    final e = widget.edit;
    if (e == null) {
      await _c.add(
        title: title,
        note: _note.text,
        price: price,
        link: _link.text,
        tier: _tier,
        media: _media,
        targetDateMs: _target?.millisecondsSinceEpoch,
        parentId: widget.parentId,
      );
    } else {
      // Files removed while editing are really deleted now.
      for (final m in e.media) {
        if (!_media.contains(m)) await _c.deleteMediaFile(m);
      }
      await _c.updateItem(
        e.copyWith(
          title: title,
          note: _note.text.trim(),
          price: price,
          link: _link.text.trim(),
          tier: _tier,
          media: _media,
          targetDateMs: _target?.millisecondsSinceEpoch,
        ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.edit != null;
    final e0 = widget.edit;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) async {
        // Photos added but never saved are cleaned up.
        if (didPop && !_saving) {
          for (final m in _newMedia) {
            await _c.deleteMediaFile(m);
          }
        }
      },
      child: Padding(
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
                isEdit
                    ? (e0?.isPart == true ? 'Edit part' : 'Edit wish')
                    : (widget.parentId != null ? 'Add a part' : 'Make a wish'),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 92,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final m in _media)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Stack(
                          children: [
                            WishThumb(path: _c.pathOf(m), media: m, size: 92),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => setState(() => _media.remove(m)),
                                child: const CircleAvatar(
                                  radius: 11,
                                  backgroundColor: Colors.black54,
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _AddTile(
                      icon: Icons.photo_library_rounded,
                      label: 'Photos',
                      onTap: _addPhotos,
                    ),
                    _AddTile(
                      icon: Icons.photo_camera_rounded,
                      label: 'Camera',
                      onTap: _takePhoto,
                    ),
                    _AddTile(
                      icon: Icons.videocam_rounded,
                      label: 'Video',
                      onTap: _addVideo,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _link,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'Product link (optional)',
                  prefixIcon: const Icon(Icons.link_rounded),
                  suffixIcon: _fetching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          ),
                        )
                      : IconButton(
                          tooltip: 'Fill name, picture and price from the link',
                          onPressed: _fetchLink,
                          icon: const Icon(Icons.auto_fix_high_rounded),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'What do you wish for?',
                  prefixIcon: Icon(Icons.auto_awesome_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Price',
                  prefixText: '${CurrencyHelper.symbol} ',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('How much do you want it?', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<WishTier>(
                showSelectedIcon: false,
                segments: [
                  for (final t in WishTier.values)
                    ButtonSegment(value: t, label: Text(t.label)),
                ],
                selected: {_tier},
                onSelectionChanged: (s) => setState(() => _tier = s.first),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate:
                              _target ?? DateTime.now().add(const Duration(days: 30)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                        );
                        if (d != null) setState(() => _target = d);
                      },
                      icon: const Icon(Icons.event_rounded),
                      label: Text(
                        _target == null
                            ? 'Target date (optional)'
                            : 'By ${DateFormat('d MMM yyyy').format(_target!)}',
                      ),
                    ),
                  ),
                  if (_target != null)
                    IconButton(
                      onPressed: () => setState(() => _target = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _note,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (colour, size, why you want it)',
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(isEdit ? 'Save changes' : (widget.parentId != null ? 'Add part' : 'Add to wishlist')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: theme.colorScheme.primary.withValues(alpha: 0.08),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: 4),
              Text(label, style: theme.textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}
