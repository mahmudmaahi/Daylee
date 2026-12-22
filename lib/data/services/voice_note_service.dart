import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records, stores and tidies up task voice notes.
///
/// Recordings are saved as AAC/.m4a files under `<app documents>/voice_notes/`.
/// Only the file *name* is stored on the task, and resolved to a full path on
/// demand, so it survives the documents directory moving between app updates.
class VoiceNoteService {
  VoiceNoteService._();

  static final AudioRecorder _recorder = AudioRecorder();
  static const String _folder = 'voice_notes';

  static Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _folder));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Full path for a stored voice-note [name].
  static Future<String> pathFor(String name) async {
    final base = await getApplicationDocumentsDirectory();
    return p.join(base.path, _folder, name);
  }

  /// Whether microphone access is granted (asks the OS if needed).
  static Future<bool> hasPermission() async {
    try {
      return await _recorder.hasPermission();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isRecording() async {
    try {
      return await _recorder.isRecording();
    } catch (_) {
      return false;
    }
  }

  /// Begins recording. Returns the file name it will be saved under, or null
  /// when the microphone is unavailable or permission was refused.
  static Future<String?> start() async {
    if (!await hasPermission()) return null;
    final dir = await _dir();
    final name = 'vn_${DateTime.now().millisecondsSinceEpoch}.m4a';
    final path = p.join(dir.path, name);
    try {
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000),
        path: path,
      );
      return name;
    } catch (_) {
      return null;
    }
  }

  /// Stops recording and returns the saved file name, or null if nothing was
  /// captured.
  static Future<String?> stop() async {
    try {
      final path = await _recorder.stop();
      if (path == null) return null;
      return p.basename(path);
    } catch (_) {
      return null;
    }
  }

  /// Aborts the current recording without keeping the file.
  static Future<void> cancel() async {
    try {
      await _recorder.cancel();
    } catch (_) {}
  }

  /// Removes a stored voice note file.
  static Future<void> deleteFile(String name) async {
    try {
      final f = File(await pathFor(name));
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  /// Deletes any recording files that no task references any more. [keep] is
  /// the set of file names still in use.
  static Future<void> sweepOrphans(Set<String> keep) async {
    try {
      final dir = await _dir();
      await for (final entry in dir.list()) {
        if (entry is File && !keep.contains(p.basename(entry.path))) {
          await entry.delete();
        }
      }
    } catch (_) {}
  }
}
