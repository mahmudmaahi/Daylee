import 'dart:convert';

/// A photo/video belonging to a memory. Stored as a file in the app's
/// `memories_media` folder; only the file name is persisted.
class MemoryMedia {
  const MemoryMedia({required this.fileName, required this.isVideo});

  final String fileName;
  final bool isVideo;

  Map<String, dynamic> toMap() => {'f': fileName, 'v': isVideo};

  static MemoryMedia fromMap(Map m) =>
      MemoryMedia(fileName: (m['f'] as String?) ?? '', isVideo: m['v'] == true);
}

/// One saved experience — a place, a meal, an event, a moment. Everything
/// but [title] is optional, so a memory can be saved in seconds.
class MemoryItem {
  const MemoryItem({
    required this.id,
    required this.title,
    required this.momentMs,
    required this.createdAtMs,
    required this.category,
    this.media = const [],
    this.lat,
    this.lon,
    this.place = '',
    this.description = '',
    this.tags = const [],
    this.rating,
    this.voicePath,
    this.favorite = false,
    this.albumId,
  });

  final String id;
  final String title;

  /// When the memory happened (editable). [createdAtMs] is when it was saved.
  final int momentMs;
  final int createdAtMs;
  final String category;
  final List<MemoryMedia> media;

  /// Optional location.
  final double? lat;
  final double? lon;
  final String place;

  final String description;
  final List<String> tags;

  /// Optional 0–5 star rating.
  final int? rating;

  /// File name of an optional voice note.
  final String? voicePath;
  final bool favorite;

  /// Album/collection this belongs to (Phase 2).
  final String? albumId;

  DateTime get moment => DateTime.fromMillisecondsSinceEpoch(momentMs);
  DateTime get createdAt => DateTime.fromMillisecondsSinceEpoch(createdAtMs);
  bool get hasLocation => lat != null && lon != null;

  static const Object _keep = Object();

  MemoryItem copyWith({
    String? title,
    int? momentMs,
    String? category,
    List<MemoryMedia>? media,
    Object? lat = _keep,
    Object? lon = _keep,
    String? place,
    String? description,
    List<String>? tags,
    Object? rating = _keep,
    Object? voicePath = _keep,
    bool? favorite,
    Object? albumId = _keep,
  }) {
    return MemoryItem(
      id: id,
      title: title ?? this.title,
      momentMs: momentMs ?? this.momentMs,
      createdAtMs: createdAtMs,
      category: category ?? this.category,
      media: media ?? this.media,
      lat: identical(lat, _keep) ? this.lat : lat as double?,
      lon: identical(lon, _keep) ? this.lon : lon as double?,
      place: place ?? this.place,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      rating: identical(rating, _keep) ? this.rating : rating as int?,
      voicePath:
          identical(voicePath, _keep) ? this.voicePath : voicePath as String?,
      favorite: favorite ?? this.favorite,
      albumId: identical(albumId, _keep) ? this.albumId : albumId as String?,
    );
  }

  String encode() => jsonEncode({
    'id': id,
    'title': title,
    'moment': momentMs,
    'created': createdAtMs,
    'cat': category,
    'media': media.map((m) => m.toMap()).toList(),
    'lat': lat,
    'lon': lon,
    'place': place,
    'desc': description,
    'tags': tags,
    'rating': rating,
    'voice': voicePath,
    'fav': favorite,
    'album': albumId,
  });

  static MemoryItem? decode(Object? raw) {
    try {
      final m = raw is String
          ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
          : Map<String, dynamic>.from(raw as Map);
      final id = m['id'] as String?;
      if (id == null || id.isEmpty) return null;
      return MemoryItem(
        id: id,
        title: (m['title'] as String?) ?? '',
        momentMs: ((m['moment'] as num?) ?? 0).toInt(),
        createdAtMs: ((m['created'] as num?) ?? 0).toInt(),
        category: (m['cat'] as String?) ?? 'others',
        media: [
          for (final e in (m['media'] as List? ?? const []))
            MemoryMedia.fromMap(e as Map),
        ],
        lat: (m['lat'] as num?)?.toDouble(),
        lon: (m['lon'] as num?)?.toDouble(),
        place: (m['place'] as String?) ?? '',
        description: (m['desc'] as String?) ?? '',
        tags: [for (final t in (m['tags'] as List? ?? const [])) t as String],
        rating: (m['rating'] as num?)?.toInt(),
        voicePath: m['voice'] as String?,
        favorite: m['fav'] == true,
        albumId: m['album'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}
