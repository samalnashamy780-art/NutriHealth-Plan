import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'library_file_saver.dart';

class LibraryExportPathController extends ChangeNotifier {
  LibraryExportPathController({String initialDirectory = ''})
    : _savedDirectory = initialDirectory;

  static const _prefsKey = 'admin_library_export_directory';

  String _savedDirectory;
  bool _loaded = false;

  String get savedDirectory => _savedDirectory;
  bool get hasSavedDirectory => _savedDirectory.trim().isNotEmpty;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_prefsKey);
      if (stored != null && stored.trim().isNotEmpty) {
        _savedDirectory = stored.trim();
        notifyListeners();
      }
    } catch (_) {
      // Gracefully ignore persistence errors in isolated widget tests.
    }
  }

  Future<void> savePathOrDirectory(String pathOrDir) async {
    final trimmed = pathOrDir.trim();
    if (trimmed.isEmpty) {
      _savedDirectory = '';
      _loaded = true;
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_prefsKey);
      } catch (_) {}
      return;
    }

    final directory = extractDirectoryFromPath(trimmed);
    _savedDirectory = directory.isEmpty ? trimmed : directory;
    _loaded = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, _savedDirectory);
    } catch (_) {
      // Gracefully ignore persistence errors in isolated widget tests.
    }
  }

  String resolveFilePath({String? section, DateTime? now}) {
    final fileName = buildLibraryExportFileName(section: section, now: now);
    if (kIsWeb && hasPickedDirectory && pickedDirectoryLabel.isNotEmpty) {
      return '$pickedDirectoryLabel/$fileName';
    }
    if (!hasSavedDirectory) {
      return '';
    }
    return resolveLibraryExportPath(
      savedPathOrDir: _savedDirectory,
      defaultFileName: fileName,
    );
  }
}
