class Allergen {
  const Allergen({
    required this.allergenId,
    required this.allergenCode,
    required this.nameAr,
    required this.nameEn,
    required this.description,
    required this.isActive,
  });

  final int allergenId;
  final String? allergenCode;
  final String nameAr;
  final String? nameEn;
  final String? description;
  final bool isActive;

  static Allergen fromJson(Map<String, dynamic> json) {
    return Allergen(
      allergenId: json['allergen_id'] as int,
      allergenCode: json['allergen_code'] as String?,
      nameAr: json['name_ar'] as String,
      nameEn: json['name_en'] as String?,
      description: json['description'] as String?,
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : json['is_active']?.toString() == '1',
    );
  }
}

class AllergenPage {
  const AllergenPage({
    required this.allergens,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<Allergen> allergens;
  final int currentPage;
  final int lastPage;
  final int total;
}
