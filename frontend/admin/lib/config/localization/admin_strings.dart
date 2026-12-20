enum AdminLocale { ar, en }

abstract final class AdminStrings {
  static String appTitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إدارة منصة التغذية',
      AdminLocale.en => 'Nutrition Platform Administration',
    };
  }

  static String foundation(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'أساس تطبيق الإدارة',
      AdminLocale.en => 'Administration foundation',
    };
  }

  static String nutrients(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'العناصر الغذائية',
      AdminLocale.en => 'Nutrients',
    };
  }

  static String nutrientCreate(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إضافة عنصر غذائي',
      AdminLocale.en => 'Create nutrient',
    };
  }

  static String nutrientEdit(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تعديل عنصر غذائي',
      AdminLocale.en => 'Edit nutrient',
    };
  }

  static String nutrientCode(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'رمز العنصر الغذائي',
      AdminLocale.en => 'Nutrient code',
    };
  }

  static String arabicName(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'الاسم بالعربية',
      AdminLocale.en => 'Arabic name',
    };
  }

  static String englishName(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'الاسم بالإنجليزية',
      AdminLocale.en => 'English name',
    };
  }

  static String nutrientGroup(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'مجموعة العنصر',
      AdminLocale.en => 'Nutrient group',
    };
  }

  static String measurementUnit(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'وحدة القياس',
      AdminLocale.en => 'Measurement unit',
    };
  }

  static String description(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'الوصف',
      AdminLocale.en => 'Description',
    };
  }

  static String active(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'نشط',
      AdminLocale.en => 'Active',
    };
  }

  static String inactive(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'غير نشط',
      AdminLocale.en => 'Inactive',
    };
  }

  static String allGroups(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'كل المجموعات',
      AdminLocale.en => 'All groups',
    };
  }

  static String allStatuses(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'كل الحالات',
      AdminLocale.en => 'All statuses',
    };
  }

  static String searchNutrients(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'ابحث بالرمز أو الاسم',
      AdminLocale.en => 'Search by code or name',
    };
  }

  static String noNutrients(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'لا توجد عناصر غذائية',
      AdminLocale.en => 'No nutrients found',
    };
  }

  static String required(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'هذا الحقل مطلوب',
      AdminLocale.en => 'Required',
    };
  }

  static String invalidNutrientCode(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'استخدم أحرفًا إنجليزية كبيرة وأرقامًا وشرطة سفلية',
      AdminLocale.en => 'Use uppercase letters, digits, and underscores',
    };
  }

  static String nutrientGroupName(AdminLocale locale, String group) {
    if (locale == AdminLocale.ar) {
      return switch (group) {
        'energy' => 'الطاقة',
        'protein' => 'البروتين',
        'carbohydrate' => 'الكربوهيدرات',
        'fat' => 'الدهون',
        'fiber' => 'الألياف',
        'vitamin' => 'الفيتامينات',
        'mineral' => 'المعادن',
        'electrolyte' => 'الشوارد',
        'water_fluid' => 'الماء والسوائل',
        _ => 'أخرى',
      };
    }
    return switch (group) {
      'energy' => 'Energy',
      'protein' => 'Protein',
      'carbohydrate' => 'Carbohydrate',
      'fat' => 'Fat',
      'fiber' => 'Fiber',
      'vitamin' => 'Vitamin',
      'mineral' => 'Mineral',
      'electrolyte' => 'Electrolyte',
      'water_fluid' => 'Water and fluid',
      _ => 'Other',
    };
  }
}
