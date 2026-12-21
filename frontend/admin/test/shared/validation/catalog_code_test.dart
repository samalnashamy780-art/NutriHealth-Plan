import 'package:admin/shared/validation/catalog_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts uppercase catalog codes with digits and underscores', () {
    expect(hasValidCatalogCodeFormat('BMI_1'), isTrue);
    expect(hasValidCatalogCodeFormat('A'), isTrue);
    expect(hasValidCatalogCodeFormat('VITAMIN2'), isTrue);
    expect(hasValidCatalogCodeFormat('  BMI_1  '), isTrue);
  });

  test('rejects lowercase, leading digits, spaces, and punctuation', () {
    expect(hasValidCatalogCodeFormat('bmi_1'), isFalse);
    expect(hasValidCatalogCodeFormat('1BMI'), isFalse);
    expect(hasValidCatalogCodeFormat('BMI 1'), isFalse);
    expect(hasValidCatalogCodeFormat('BMI-1'), isFalse);
    expect(hasValidCatalogCodeFormat(List.filled(81, 'A').join()), isFalse);
    expect(hasValidCatalogCodeFormat(''), isFalse);
  });
}
