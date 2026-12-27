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

String defaultLibraryExportDirectory() => '';

String defaultLibraryExportPath({String? section, DateTime? now}) =>
    buildLibraryExportFileName(section: section, now: now);

String extractDirectoryFromPath(String pathOrDir) => '';

String resolveLibraryExportPath({
  required String savedPathOrDir,
  required String defaultFileName,
}) => savedPathOrDir.trim().isEmpty ? defaultFileName : savedPathOrDir.trim();

bool isValidSavePath(String pathOrDir) => pathOrDir.trim().isNotEmpty;

bool get supportsNativePathPicker => false;

bool get hasPickedDirectory => false;

String get pickedDirectoryLabel => '';

Future<bool> restoreLibraryExportDirectory() async => false;

Future<bool> ensureDirectoryPermission() async => false;

Future<String?> pickLibraryExportPath(
  String initialPath, {
  String defaultFileName = 'library.json',
}) async => null;

Future<String> saveLibraryJsonFile({
  required String pathOrName,
  required String content,
}) {
  throw UnsupportedError('Saving files is not supported on this platform.');
}
