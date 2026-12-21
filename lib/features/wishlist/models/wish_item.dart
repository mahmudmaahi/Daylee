import 'dart:convert';

/// How badly something is wanted. Order in the list is the real priority;
/// the tier is a label that makes the list easy to scan.
enum WishTier { must, want, dream }

extension WishTierX on WishTier {
  String get label => switch (this) {
    WishTier.must => 'Must have',
    WishTier.want => 'Want',
    WishTier.dream => 'Someday',
  };
}

class WishMedia {
  const WishMedia({required this.fileName, required this.isVideo});

  /// File inside the app's `wishlist_media` folder.
  final String fileName;
  final bool isVideo;

  Map<String, dynamic> toMap() => {'f': fileName, 'v': isVideo};

  static WishMedia fromMap(Map<String, dynamic> m) =>
      WishMedia(fileName: (m['f'] as String?) ?? '', isVideo: m['v'] == true);
}

class WishItem {
  const WishItem({
    required this.id,
    required this.title,
    required this.createdAtMs,
    this.note = '',
    this.price = 0,
    this.saved = 0,
    this.link = '',
    this.tier = WishTier.want,
    this.order = 0,
    this.media = const [],
    this.targetDateMs,
    this.boughtAtMs,
    this.pricePaid,
    this.parentId,
    this.included = true,
    this.childrenTotal = 0,
    this.childCount = 0,
  });

  final String id;
  final String title;
  final String note;
  final double price;

  /// Money already put aside for this wish.
  final double saved;
  final String link;
  final WishTier tier;

  /// Position in the list: 0 is the top priority.
  final int order;
  final List<WishMedia> media;
  final int? targetDateMs;
  final int createdAtMs;
  final int? boughtAtMs;
  final double? pricePaid;

  /// Set when this is a part/option of another wish (a PC's GPU, a watch's
  /// strap). Parts live inside their parent and never show on the main list.
  final String? parentId;

  /// For a part: whether it counts towards the parent's total. Lets one
  /// parent hold alternatives (three straps) and count only the chosen one.
  final bool included;

  /// Not stored: the combined price of this wish's included parts, filled in
  /// when the list loads.
  final double childrenTotal;
  final int childCount;

  bool get isPart => parentId != null;
  bool get hasParts => childCount > 0;

  /// Own price plus every included part (parts can have parts too).
  double get total => price + childrenTotal;

  bool get isBought => boughtAtMs != null;
  double get remaining => (total - saved).clamp(0, double.infinity).toDouble();
  double get progress =>
      total <= 0 ? 0 : (saved / total).clamp(0.0, 1.0).toDouble();
  DateTime? get targetDate =>
      targetDateMs == null ? null : DateTime.fromMillisecondsSinceEpoch(targetDateMs!);

  /// Days since the wish was added: a "sleep on it" signal against impulse
  /// buys.
  int get ageDays => DateTime.now()
      .difference(DateTime.fromMillisecondsSinceEpoch(createdAtMs))
      .inDays;

  WishItem copyWith({
    String? title,
    String? note,
    double? price,
    double? saved,
    String? link,
    WishTier? tier,
    int? order,
    List<WishMedia>? media,
    Object? targetDateMs = _keep,
    Object? boughtAtMs = _keep,
    Object? pricePaid = _keep,
    bool? included,
    double? childrenTotal,
    int? childCount,
  }) {
    return WishItem(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      price: price ?? this.price,
      saved: saved ?? this.saved,
      link: link ?? this.link,
      tier: tier ?? this.tier,
      order: order ?? this.order,
      media: media ?? this.media,
      targetDateMs: identical(targetDateMs, _keep)
          ? this.targetDateMs
          : targetDateMs as int?,
      createdAtMs: createdAtMs,
      boughtAtMs: identical(boughtAtMs, _keep)
          ? this.boughtAtMs
          : boughtAtMs as int?,
      pricePaid: identical(pricePaid, _keep)
          ? this.pricePaid
          : pricePaid as double?,
      parentId: parentId,
      included: included ?? this.included,
      childrenTotal: childrenTotal ?? this.childrenTotal,
      childCount: childCount ?? this.childCount,
    );
  }

  static const Object _keep = Object();

  String encode() => jsonEncode({
    'id': id,
    'title': title,
    'note': note,
    'price': price,
    'saved': saved,
    'link': link,
    'tier': tier.name,
    'order': order,
    'media': media.map((m) => m.toMap()).toList(),
    'target': targetDateMs,
    'created': createdAtMs,
    'bought': boughtAtMs,
    'paid': pricePaid,
    'parent': parentId,
    'inc': included,
  });

  static WishItem? decode(Object? raw) {
    try {
      final Map<String, dynamic> m = raw is String
          ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
          : Map<String, dynamic>.from(raw as Map);
      return WishItem(
        id: m['id'] as String,
        title: (m['title'] as String?) ?? '',
        note: (m['note'] as String?) ?? '',
        price: ((m['price'] as num?) ?? 0).toDouble(),
        saved: ((m['saved'] as num?) ?? 0).toDouble(),
        link: (m['link'] as String?) ?? '',
        tier: WishTier.values.firstWhere(
          (t) => t.name == m['tier'],
          orElse: () => WishTier.want,
        ),
        order: ((m['order'] as num?) ?? 0).toInt(),
        media: [
          for (final e in (m['media'] as List? ?? const []))
            WishMedia.fromMap(Map<String, dynamic>.from(e as Map)),
        ],
        targetDateMs: (m['target'] as num?)?.toInt(),
        createdAtMs: ((m['created'] as num?) ?? 0).toInt(),
        boughtAtMs: (m['bought'] as num?)?.toInt(),
        pricePaid: (m['paid'] as num?)?.toDouble(),
        parentId: m['parent'] as String?,
        included: m['inc'] != false,
      );
    } catch (_) {
      return null;
    }
  }
}
