import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../features/memories/models/memory_item.dart';

/// Stores memory photos/videos in a private app folder (`memories_media`),
/// so they survive the originals being removed from the gallery.
class MemoryMediaService {
  MemoryMediaService._();

  static const _uuid = Uuid();
  static Directory? _dir;

  static Future<Directory> _ensureDir() async {
    if (_dir != null) return _dir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'memories_media'));
    if (!await dir.exists()) await dir.create(recursive: true);
    _dir = dir;
    return dir;
  }

  static bool get ready => _dir != null;

  /// Prepares the folder up front (call on controller init).
  static Future<void> prepare() async {
    if (kIsWeb) return;
    await _ensureDir();
  }

  static String pathOf(MemoryMedia media) =>
      p.join(_dir?.path ?? '', media.fileName);

  static String pathForName(String fileName) =>
      p.join(_dir?.path ?? '', fileName);

  /// Copies a picked file into the app folder and returns its [MemoryMedia].
  static Future<MemoryMedia?> import(String sourcePath, {required bool isVideo}) async {
    try {
      final dir = await _ensureDir();
      final ext = p.extension(sourcePath).isEmpty
          ? (isVideo ? '.mp4' : '.jpg')
          : p.extension(sourcePath);
      final name = '${_uuid.v4()}$ext';
      await File(sourcePath).copy(p.join(dir.path, name));
      return MemoryMedia(fileName: name, isVideo: isVideo);
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteFiles(Iterable<MemoryMedia> media) async {
    await deleteNames(media.map((m) => m.fileName));
  }

  /// Deletes files by name (isVideo is irrelevant — the path is name-only).
  static Future<void> deleteNames(Iterable<String> names) async {
    for (final name in names) {
      try {
        final f = File(pathForName(name));
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  /// Deletes any file in the folder whose name is not in [keep].
  static Future<void> sweepOrphans(Set<String> keep) async {
    try {
      final dir = await _ensureDir();
      await for (final e in dir.list()) {
        if (e is File) {
          final name = p.basename(e.path);
          if (!keep.contains(name)) {
            try {
              await e.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
  }
}
