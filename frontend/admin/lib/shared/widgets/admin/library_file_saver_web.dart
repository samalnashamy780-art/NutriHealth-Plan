import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

const _idbName = 'nutri_admin_exports';
const _idbStore = 'handles';
const _idbKey = 'export_dir';

JSObject? _selectedDirectoryHandle;
String _selectedDirectoryName = '';
bool _restoreAttempted = false;

String formatExportDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String buildLibraryExportFileName({String? section, DateTime? now}) {
  final prefix = (section == null || section.trim().isEmpty)
      ? 'library'
      : section.trim();
  final dateStr = formatExportDate(now ?? DateTime.now());
  return '${prefix}_$dateStr.json';
}

String defaultLibraryExportDirectory() => _selectedDirectoryName;

String defaultLibraryExportPath({String? section, DateTime? now}) {
  final fileName = buildLibraryExportFileName(section: section, now: now);
  if (_selectedDirectoryName.isNotEmpty) {
    return '$_selectedDirectoryName/$fileName';
  }
  return fileName;
}

String extractDirectoryFromPath(String pathOrDir) {
  final trimmed = pathOrDir.trim();
  if (trimmed.isEmpty) return '';
  final normalized = trimmed.replaceAll('\\', '/');
  if (normalized.toLowerCase().endsWith('.json')) {
    final lastSlash = normalized.lastIndexOf('/');
    if (lastSlash < 0) return '';
    return normalized.substring(0, lastSlash);
  }
  return normalized.endsWith('/')
      ? normalized.substring(0, normalized.length - 1)
      : normalized;
}

String resolveLibraryExportPath({
  required String savedPathOrDir,
  required String defaultFileName,
}) {
  final trimmed = savedPathOrDir.trim();
  if (trimmed.isEmpty) return defaultFileName;
  final normalized = trimmed.replaceAll('\\', '/');
  if (normalized.toLowerCase().endsWith('.json')) {
    return normalized;
  }
  final cleanDir = normalized.endsWith('/')
      ? normalized.substring(0, normalized.length - 1)
      : normalized;
  return '$cleanDir/$defaultFileName';
}

bool isValidSavePath(String pathOrDir) {
  final trimmed = pathOrDir.trim();
  if (trimmed.isEmpty) return false;
  return !RegExp(r'[<>"|?*]').hasMatch(trimmed);
}

bool get supportsNativePathPicker =>
    globalContext.hasProperty('showDirectoryPicker'.toJS).toDart;

bool get hasPickedDirectory => _selectedDirectoryHandle != null;

String get pickedDirectoryLabel => _selectedDirectoryName;

Future<web.IDBDatabase?> _openHandleDb() async {
  try {
    final completer = Completer<web.IDBDatabase?>();
    final request = web.window.indexedDB.open(_idbName, 1);
    request.onupgradeneeded = ((web.IDBVersionChangeEvent _) {
      final db = request.result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_idbStore)) {
        db.createObjectStore(_idbStore);
      }
    }).toJS;
    request.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) {
        completer.complete(request.result as web.IDBDatabase?);
      }
    }).toJS;
    request.onerror = ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS;
    return await completer.future;
  } catch (_) {
    return null;
  }
}

Future<void> _persistHandle(JSObject handle) async {
  final db = await _openHandleDb();
  if (db == null) return;
  try {
    final tx = db.transaction(_idbStore.toJS, 'readwrite');
    final store = tx.objectStore(_idbStore);
    store.put(handle, _idbKey.toJS);
  } catch (_) {
    // Ignore storage errors; handle remains usable in memory.
  } finally {
    db.close();
  }
}

Future<bool> restoreLibraryExportDirectory() async {
  if (_selectedDirectoryHandle != null) return true;
  if (_restoreAttempted) return false;
  _restoreAttempted = true;

  final db = await _openHandleDb();
  if (db == null) return false;
  try {
    final completer = Completer<JSObject?>();
    final tx = db.transaction(_idbStore.toJS, 'readonly');
    final store = tx.objectStore(_idbStore);
    final req = store.get(_idbKey.toJS);
    req.onsuccess = ((web.Event _) {
      final res = req.result;
      if (!completer.isCompleted) {
        completer.complete(res as JSObject?);
      }
    }).toJS;
    req.onerror = ((web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS;
    final handle = await completer.future;
    if (handle != null) {
      _selectedDirectoryHandle = handle;
      final nameAny = handle.getProperty<JSAny?>('name'.toJS);
      _selectedDirectoryName =
          nameAny == null ? '' : (nameAny as JSString).toDart;
      return true;
    }
    return false;
  } catch (_) {
    return false;
  } finally {
    db.close();
  }
}

Future<bool> ensureDirectoryPermission() async {
  final handle = _selectedDirectoryHandle;
  if (handle == null) return false;
  try {
    final opts = JSObject()..setProperty('mode'.toJS, 'readwrite'.toJS);
    final queryRes = await handle
        .callMethod<JSPromise<JSAny?>>('queryPermission'.toJS, opts)
        .toDart;
    final status = queryRes == null ? '' : (queryRes as JSString).toDart;
    if (status == 'granted') return true;
    if (status == 'prompt') {
      final reqRes = await handle
          .callMethod<JSPromise<JSAny?>>('requestPermission'.toJS, opts)
          .toDart;
      final reqStatus = reqRes == null ? '' : (reqRes as JSString).toDart;
      return reqStatus == 'granted';
    }
    return false;
  } catch (_) {
    return false;
  }
}

Future<String?> pickLibraryExportPath(
  String initialPath, {
  String defaultFileName = 'library.json',
}) async {
  if (!supportsNativePathPicker) return null;

  final options = JSObject()..setProperty('mode'.toJS, 'readwrite'.toJS);
  try {
    final promise = globalContext.callMethod<JSPromise<JSAny?>>(
      'showDirectoryPicker'.toJS,
      options,
    );
    final handleAny = await promise.toDart;
    if (handleAny == null) return null;
    final handle = handleAny as JSObject;
    _selectedDirectoryHandle = handle;
    _restoreAttempted = true;
    final nameAny = handle.getProperty<JSAny?>('name'.toJS);
    _selectedDirectoryName = nameAny == null ? '' : (nameAny as JSString).toDart;
    await _persistHandle(handle);
    if (_selectedDirectoryName.isNotEmpty) {
      return '$_selectedDirectoryName/$defaultFileName';
    }
    return defaultFileName;
  } catch (error) {
    final message = error.toString();
    if (message.contains('AbortError')) {
      return null;
    }
    rethrow;
  }
}

Future<String> saveLibraryJsonFile({
  required String pathOrName,
  required String content,
}) async {
  final normalized = pathOrName.trim().replaceAll('\\', '/');
  final rawBaseName = normalized.split('/').last.trim();
  final fileName = rawBaseName.isEmpty
      ? 'library.json'
      : (rawBaseName.toLowerCase().endsWith('.json')
            ? rawBaseName
            : '$rawBaseName.json');

  await restoreLibraryExportDirectory();
  final dirHandle = _selectedDirectoryHandle;
  if (dirHandle != null) {
    final granted = await ensureDirectoryPermission();
    if (granted) {
      final createOpts = JSObject()..setProperty('create'.toJS, true.toJS);
      final fileHandlePromise = dirHandle.callMethod<JSPromise<JSAny?>>(
        'getFileHandle'.toJS,
        fileName.toJS,
        createOpts,
      );
      final fileHandle = (await fileHandlePromise.toDart)! as JSObject;

      final writablePromise = fileHandle.callMethod<JSPromise<JSAny?>>(
        'createWritable'.toJS,
      );
      final writable = (await writablePromise.toDart)! as JSObject;

      final writePromise = writable.callMethod<JSPromise<JSAny?>>(
        'write'.toJS,
        content.toJS,
      );
      await writePromise.toDart;

      final closePromise = writable.callMethod<JSPromise<JSAny?>>('close'.toJS);
      await closePromise.toDart;

      return _selectedDirectoryName.isNotEmpty
          ? '$_selectedDirectoryName/$fileName'
          : fileName;
    }
  }

  // Fallback for browsers without File System Access API or if permission was denied.
  final bytes = utf8.encode(content);
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return fileName;
}
