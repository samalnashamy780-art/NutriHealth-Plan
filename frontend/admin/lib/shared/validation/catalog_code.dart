final RegExp _catalogCodePattern = RegExp(r'^[A-Z][A-Z0-9_]*$');

bool hasValidCatalogCodeFormat(String value) {
  final code = value.trim();
  return code.length <= 80 && _catalogCodePattern.hasMatch(code);
}
