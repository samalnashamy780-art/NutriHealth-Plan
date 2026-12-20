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

  static String dataSources(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'مصادر البيانات',
      AdminLocale.en => 'Data sources',
    };
  }

  static String dataSourceCreate(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إضافة مصدر بيانات',
      AdminLocale.en => 'Create data source',
    };
  }

  static String dataSourceEdit(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تعديل مصدر البيانات',
      AdminLocale.en => 'Edit data source',
    };
  }

  static String dataSourceName(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'اسم المصدر',
      AdminLocale.en => 'Source name',
    };
  }

  static String dataSourceCode(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'رمز المصدر',
      AdminLocale.en => 'Source code',
    };
  }

  static String dataSourcePublisher(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'الناشر',
      AdminLocale.en => 'Publisher',
    };
  }

  static String dataSourcePublisherType(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'نوع الجهة الناشرة',
      AdminLocale.en => 'Publisher type',
    };
  }

  static String dataSourceType(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'نوع المصدر',
      AdminLocale.en => 'Source type',
    };
  }

  static String dataSourcePublicationYear(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'سنة النشر',
      AdminLocale.en => 'Publication year',
    };
  }

  static String dataSourceUrl(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'رابط المصدر',
      AdminLocale.en => 'Source URL',
    };
  }

  static String dataSourceCitation(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'نص الاستشهاد المرجعي',
      AdminLocale.en => 'Citation text',
    };
  }

  static String dataSourceAccessedOn(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تاريخ الاطلاع (YYYY-MM-DD)',
      AdminLocale.en => 'Accessed on (YYYY-MM-DD)',
    };
  }

  static String dataSourceLicenseNote(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'ملاحظة الترخيص',
      AdminLocale.en => 'License note',
    };
  }

  static String searchDataSources(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'ابحث بالرمز أو الاسم أو الناشر',
      AdminLocale.en => 'Search by code, name, or publisher',
    };
  }

  static String allSourceTypes(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'كل أنواع المصادر',
      AdminLocale.en => 'All source types',
    };
  }

  static String allPublisherTypes(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'كل أنواع الجهات',
      AdminLocale.en => 'All publisher types',
    };
  }

  static String noDataSources(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'لا توجد مصادر بيانات',
      AdminLocale.en => 'No data sources found',
    };
  }

  static String invalidPublicationYear(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'أدخل سنة بين 1900 و2100',
      AdminLocale.en => 'Enter a year between 1900 and 2100',
    };
  }

  static String invalidAccessedOn(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'أدخل التاريخ بصيغة YYYY-MM-DD',
      AdminLocale.en => 'Enter the date as YYYY-MM-DD',
    };
  }

  static String sourceTypeName(AdminLocale locale, String type) {
    if (locale == AdminLocale.ar) {
      return switch (type) {
        'food_database' => 'قاعدة بيانات أغذية',
        'nutrient_reference' => 'مرجع مغذيات',
        'guideline' => 'إرشادات',
        'literature' => 'أبحاث وأدبيات',
        _ => 'أخرى',
      };
    }
    return switch (type) {
      'food_database' => 'Food database',
      'nutrient_reference' => 'Nutrient reference',
      'guideline' => 'Guideline',
      'literature' => 'Literature',
      _ => 'Other',
    };
  }

  static String publisherTypeName(AdminLocale locale, String type) {
    if (locale == AdminLocale.ar) {
      return switch (type) {
        'government' => 'جهة حكومية',
        'international_body' => 'منظمة دولية',
        'professional_society' => 'جمعية مهنية',
        'academic' => 'جهة أكاديمية',
        'commercial' => 'جهة تجارية',
        'internal' => 'داخلي',
        _ => 'أخرى',
      };
    }
    return switch (type) {
      'government' => 'Government',
      'international_body' => 'International body',
      'professional_society' => 'Professional society',
      'academic' => 'Academic',
      'commercial' => 'Commercial',
      'internal' => 'Internal',
      _ => 'Other',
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
