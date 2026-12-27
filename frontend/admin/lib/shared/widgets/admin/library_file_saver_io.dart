import 'dart:io';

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

String defaultLibraryExportDirectory() {
  final sep = Platform.pathSeparator;
  final home = Platform.environment['USERPROFILE'] ??
      Platform.environment['HOME'] ??
      Directory.current.path;
  final downloads = Directory('$home${sep}Downloads');
  if (downloads.existsSync()) {
    return downloads.path;
  }
  return home;
}

String defaultLibraryExportPath({String? section, DateTime? now}) {
  final sep = Platform.pathSeparator;
  final dir = defaultLibraryExportDirectory();
  final fileName = buildLibraryExportFileName(section: section, now: now);
  return '$dir$sep$fileName';
}

String extractDirectoryFromPath(String pathOrDir) {
  final trimmed = pathOrDir.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.toLowerCase().endsWith('.json')) {
    return File(trimmed).parent.path;
  }
  return trimmed;
}

String resolveLibraryExportPath({
  required String savedPathOrDir,
  required String defaultFileName,
}) {
  final trimmed = savedPathOrDir.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  if (trimmed.toLowerCase().endsWith('.json')) {
    return trimmed;
  }
  final sep = Platform.pathSeparator;
  final cleanDir = trimmed.endsWith(sep) || trimmed.endsWith('/')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
  return '$cleanDir$sep$defaultFileName';
}

bool isValidSavePath(String pathOrDir) {
  final trimmed = pathOrDir.trim();
  if (trimmed.isEmpty) return false;
  if (Platform.isWindows) {
    // Allow drive letter prefix like "C:\" or "D:/"
    final withoutDrive = RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(trimmed)
        ? trimmed.substring(2)
        : trimmed;
    if (RegExp(r'[<>"|?*]').hasMatch(withoutDrive)) {
      return false;
    }
    if (withoutDrive.contains(':')) {
      return false;
    }
  }
  return true;
}

bool get supportsNativePathPicker => Platform.isWindows;

bool get hasPickedDirectory => false;

String get pickedDirectoryLabel => '';

Future<bool> restoreLibraryExportDirectory() async => false;

Future<bool> ensureDirectoryPermission() async => false;

Future<String?> pickLibraryExportPath(
  String initialPath, {
  String defaultFileName = 'library.json',
}) async {
  if (!Platform.isWindows) return null;
  final trimmed = initialPath.trim();
  final escapedInitial = trimmed.replaceAll("'", "''");
  final escapedFileName = defaultFileName.replaceAll("'", "''");
  final script = [
    'Add-Type -AssemblyName System.Windows.Forms',
    r'$dlg = New-Object System.Windows.Forms.SaveFileDialog',
    r"$dlg.Filter = 'JSON files (*.json)|*.json|All files (*.*)|*.*'",
    r"$dlg.DefaultExt = 'json'",
    "\$dlg.FileName = '$escapedFileName'",
    if (trimmed.isNotEmpty)
      "\$raw = '$escapedInitial'; "
          r'if (Test-Path $raw -PathType Container) { $dlg.InitialDirectory = $raw } '
          r'else { $initDir = Split-Path -Parent $raw; '
          r'if ($initDir -and (Test-Path $initDir)) { $dlg.InitialDirectory = $initDir }; '
          r'$initName = Split-Path -Leaf $raw; '
          r'if ($initName -and $initName.ToLower().EndsWith(".json")) { $dlg.FileName = $initName } }',
    r'if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { [Console]::Out.Write($dlg.FileName) }',
  ].join('; ');

  final result = await Process.run(
    'powershell',
    ['-NoProfile', '-Sta', '-Command', script],
  );
  if (result.exitCode != 0) return null;
  final selected = result.stdout.toString().trim();
  return selected.isEmpty ? null : selected;
}

Future<String> saveLibraryJsonFile({
  required String pathOrName,
  required String content,
}) async {
  final target = pathOrName.trim();
  if (!isValidSavePath(target)) {
    throw const FileSystemException('Invalid save path.');
  }
  final file = File(target);
  final parent = file.parent;
  if (!parent.existsSync()) {
    await parent.create(recursive: true);
  }
  await file.writeAsString(content, flush: true);
  return file.path;
}
