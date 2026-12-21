import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../data/repositories/money_repository.dart';
import '../../../data/services/hive_service.dart';
import '../../money_management/controllers/money_controller.dart';
import '../../money_management/models/money_transaction.dart';
import '../models/wish_item.dart';

/// What could be read from a product link.
class LinkPreview {
  const LinkPreview({this.title = '', this.imageUrl = '', this.price});

  final String title;
  final String imageUrl;
  final double? price;
  bool get isEmpty => title.isEmpty && imageUrl.isEmpty && price == null;
}

class WishlistController extends GetxController {
  final items = <WishItem>[].obs;
  final showBought = false.obs;
  final query = ''.obs;

  static const _uuid = Uuid();
  Directory? _mediaDir;

  MoneyRepository get _money => Get.find<MoneyRepository>();

  @override
  void onInit() {
    super.onInit();
    _load();
    _prepareMediaDir();
  }

  // ── Reading ─────────────────────────────────────────────────

  void _load() {
    final box = HiveService.box(HiveService.wishlistBox);
    final list = <WishItem>[
      for (final raw in box.values)
        if (WishItem.decode(raw) case final item?) item,
    ]..sort((a, b) => a.order.compareTo(b.order));
    // Roll part prices up into their parents (deepest first via recursion).
    final byParent = <String, List<WishItem>>{};
    for (final w in list) {
      if (w.parentId != null) (byParent[w.parentId!] ??= []).add(w);
    }
    double totalOf(WishItem w, int depth) {
      if (depth > 6) return w.price;
      var sum = w.price;
      for (final c in byParent[w.id] ?? const <WishItem>[]) {
        if (c.included) sum += totalOf(c, depth + 1);
      }
      return sum;
    }

    items.assignAll([
      for (final w in list)
        w.copyWith(
          childCount: byParent[w.id]?.length ?? 0,
          childrenTotal: totalOf(w, 0) - w.price,
        ),
    ]);
  }

  /// Parts and options that belong to [id], in the order they were added.
  List<WishItem> partsOf(String id) =>
      items.where((e) => e.parentId == id).toList();

  List<WishItem> get active =>
      items.where((e) => !e.isBought && e.parentId == null).toList();

  List<WishItem> get bought =>
      items.where((e) => e.isBought && e.parentId == null).toList()
        ..sort((a, b) => b.boughtAtMs!.compareTo(a.boughtAtMs!));

  List<WishItem> get visible {
    final base = showBought.value ? bought : active;
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return base;
    return base
        .where(
          (e) =>
              e.title.toLowerCase().contains(q) ||
              e.note.toLowerCase().contains(q),
        )
        .toList();
  }

  double get totalWanted => active.fold(0.0, (s, e) => s + e.total);
  double get totalSaved => active.fold(0.0, (s, e) => s + e.saved);
  double get totalRemaining => active.fold(0.0, (s, e) => s + e.remaining);
  double get totalSpentOnBought =>
      bought.fold(0.0, (s, e) => s + (e.pricePaid ?? e.total));

  /// Money that is free to spend right now (not savings).
  double get spendableNow => _money.totalSpendable;

  /// The most important wishes that can be bought outright with the money
  /// that is free right now, walking down the priority list.
  List<WishItem> get affordableNow {
    var budget = spendableNow;
    final out = <WishItem>[];
    for (final w in active) {
      if (w.total <= 0) continue;
      if (w.remaining <= budget) {
        out.add(w);
        budget -= w.remaining;
      }
    }
    return out;
  }

  WishItem? byId(String id) => items.firstWhereOrNull((e) => e.id == id);

  // ── Writing ─────────────────────────────────────────────────

  Future<void> _save(WishItem item) async {
    await HiveService.box(HiveService.wishlistBox).put(item.id, item.encode());
  }

  Future<WishItem> add({
    required String title,
    String note = '',
    double price = 0,
    String link = '',
    WishTier tier = WishTier.want,
    List<WishMedia> media = const [],
    int? targetDateMs,
    String? parentId,
  }) async {
    final nextOrder = items.isEmpty
        ? 0
        : items.map((e) => e.order).reduce((a, b) => a > b ? a : b) + 1;
    final item = WishItem(
      parentId: parentId,
      id: _uuid.v4(),
      title: title.trim(),
      note: note.trim(),
      price: price,
      link: link.trim(),
      tier: tier,
      order: nextOrder,
      media: media,
      targetDateMs: targetDateMs,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _save(item);
    _load();
    return item;
  }

  Future<void> updateItem(WishItem item) async {
    await _save(item);
    _load();
  }

  Future<void> delete(String id) async {
    for (final part in partsOf(id)) {
      await delete(part.id);
    }
    final item = byId(id);
    if (item != null) {
      for (final m in item.media) {
        try {
          final f = File(pathOf(m));
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }
    }
    await HiveService.box(HiveService.wishlistBox).delete(id);
    _load();
  }

  /// Drag-and-drop reorder of the open wishes.
  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = active;
    if (newIndex > oldIndex) newIndex -= 1;
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    for (var i = 0; i < list.length; i++) {
      if (list[i].order != i) await _save(list[i].copyWith(order: i));
    }
    _load();
  }

  Future<void> moveToTop(WishItem item) async {
    final list = active;
    final from = list.indexWhere((e) => e.id == item.id);
    if (from <= 0) return;
    await reorder(from, 0);
  }

  Future<void> addSaved(WishItem item, double amount) async {
    final next = (item.saved + amount).clamp(0, double.infinity).toDouble();
    await updateItem(item.copyWith(saved: next));
  }

  /// Marks a wish as bought and, optionally, records the purchase as an
  /// expense in the wallet it was paid from. Returns false when the expense
  /// could not be recorded (the wish is then left as it was).
  Future<bool> markBought(
    WishItem item, {
    required double paid,
    String? walletId,
  }) async {
    if (walletId != null && paid > 0) {
      final ok = await Get.find<MoneyController>().addTransaction(
        type: MoneyTransactionType.expense,
        amount: paid,
        category: 'shopping',
        walletId: walletId,
        date: DateTime.now(),
        note: 'Wishlist: ${item.title}',
      );
      if (!ok) return false;
    }
    await updateItem(
      item.copyWith(
        boughtAtMs: DateTime.now().millisecondsSinceEpoch,
        pricePaid: paid,
      ),
    );
    return true;
  }

  Future<void> restore(WishItem item) async {
    final nextOrder = active.isEmpty
        ? 0
        : active.map((e) => e.order).reduce((a, b) => a > b ? a : b) + 1;
    await updateItem(item.copyWith(boughtAtMs: null, pricePaid: null, order: nextOrder));
  }

  // ── Media ───────────────────────────────────────────────────

  Future<void> _prepareMediaDir() async {
    if (kIsWeb) return;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'wishlist_media'));
    if (!await dir.exists()) await dir.create(recursive: true);
    _mediaDir = dir;
    items.refresh(); // thumbnails can resolve their files now
  }

  String pathOf(WishMedia media) =>
      p.join(_mediaDir?.path ?? '', media.fileName);

  bool get mediaReady => _mediaDir != null;

  /// Copies a picked photo/video into the app's own folder so it survives the
  /// original being deleted from the gallery.
  Future<WishMedia?> importMedia(String sourcePath, {required bool isVideo}) async {
    try {
      if (_mediaDir == null) await _prepareMediaDir();
      final ext = p.extension(sourcePath).isEmpty
          ? (isVideo ? '.mp4' : '.jpg')
          : p.extension(sourcePath);
      final name = '${_uuid.v4()}$ext';
      await File(sourcePath).copy(p.join(_mediaDir!.path, name));
      return WishMedia(fileName: name, isVideo: isVideo);
    } catch (_) {
      return null;
    }
  }

  Future<WishMedia?> importBytes(Uint8List bytes, {String ext = '.jpg'}) async {
    try {
      if (_mediaDir == null) await _prepareMediaDir();
      final name = '${_uuid.v4()}$ext';
      await File(p.join(_mediaDir!.path, name)).writeAsBytes(bytes);
      return WishMedia(fileName: name, isVideo: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteMediaFile(WishMedia m) async {
    try {
      final f = File(pathOf(m));
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  // ── Link preview ────────────────────────────────────────────

  /// Reads the title, picture and (when published) price from a product page.
  Future<LinkPreview> previewLink(String url) async {
    try {
      var uri = Uri.parse(url.trim());
      if (!uri.hasScheme) uri = Uri.parse('https://${url.trim()}');
      final response = await http
          .get(uri, headers: {
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36',
            'Accept-Language': 'en',
          })
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return const LinkPreview();
      final html = response.body;

      String meta(List<String> keys) {
        for (final key in keys) {
          final a = RegExp(
            '<meta[^>]+(?:property|name)=["\']$key["\'][^>]*content=["\']([^"\']*)["\']',
            caseSensitive: false,
          ).firstMatch(html);
          if (a != null) return _unescape(a.group(1)!);
          final b = RegExp(
            '<meta[^>]+content=["\']([^"\']*)["\'][^>]*(?:property|name)=["\']$key["\']',
            caseSensitive: false,
          ).firstMatch(html);
          if (b != null) return _unescape(b.group(1)!);
        }
        return '';
      }

      var title = meta(['og:title', 'twitter:title']);
      if (title.isEmpty) {
        final t = RegExp('<title[^>]*>([^<]*)</title>', caseSensitive: false)
            .firstMatch(html);
        title = t == null ? '' : _unescape(t.group(1)!.trim());
      }
      var image = meta(['og:image', 'twitter:image']);
      if (image.isNotEmpty) image = uri.resolve(image).toString();
      final priceRaw = meta([
        'product:price:amount',
        'og:price:amount',
        'twitter:data1',
      ]);
      final price = double.tryParse(priceRaw.replaceAll(RegExp('[^0-9.]'), ''));
      return LinkPreview(title: title, imageUrl: image, price: price);
    } catch (_) {
      return const LinkPreview();
    }
  }

  Future<WishMedia?> downloadImage(String url) async {
    try {
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200 || r.bodyBytes.isEmpty) return null;
      return importBytes(r.bodyBytes);
    } catch (_) {
      return null;
    }
  }

  String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&#x27;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
}
