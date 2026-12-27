import '../theme/admin_color_palette.dart';
import '../theme/admin_theme_settings.dart';

enum AdminLocale { ar, en }

abstract final class AdminStrings {
  static String appTitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إدارة منصة التغذية',
      AdminLocale.en => 'Nutrition Platform Administration',
    };
  }

  static String appearanceSettings(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'المظهر والألوان',
      AdminLocale.en => 'Appearance and colors',
    };
  }

  static String appearanceMode(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'وضع العرض',
      AdminLocale.en => 'Display mode',
    };
  }

  static String appearanceLight(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'فاتح',
      AdminLocale.en => 'Light',
    };
  }

  static String appearanceSystem(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'حسب النظام',
      AdminLocale.en => 'System',
    };
  }

  static String appearanceDark(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'داكن',
      AdminLocale.en => 'Dark',
    };
  }

  static String appearanceModeName(AdminLocale locale, AdminThemeMode mode) {
    return switch (mode) {
      AdminThemeMode.system => appearanceSystem(locale),
      AdminThemeMode.light => appearanceLight(locale),
      AdminThemeMode.dark => appearanceDark(locale),
    };
  }

  static String appearancePalette(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'لوحة الألوان',
      AdminLocale.en => 'Color palette',
    };
  }

  static String paletteName(AdminLocale locale, AdminColorPalette palette) {
    if (locale == AdminLocale.ar) {
      return switch (palette) {
        AdminColorPalette.forest => 'الغابة',
        AdminColorPalette.ocean => 'المحيط',
        AdminColorPalette.violet => 'البنفسجي',
        AdminColorPalette.terracotta => 'الطيني',
      };
    }

    return switch (palette) {
      AdminColorPalette.forest => 'Forest',
      AdminColorPalette.ocean => 'Ocean',
      AdminColorPalette.violet => 'Violet',
      AdminColorPalette.terracotta => 'Terracotta',
    };
  }

  static String appearanceSaveError(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تعذر حفظ إعدادات المظهر:',
      AdminLocale.en => 'Could not save appearance settings:',
    };
  }

  static String close(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إغلاق',
      AdminLocale.en => 'Close',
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

  static String dataReleases(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إصدارات البيانات',
      AdminLocale.en => 'Data releases',
    };
  }

  static String dataReleaseCreate(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إنشاء إصدار مسودة',
      AdminLocale.en => 'Create draft release',
    };
  }

  static String dataReleaseEdit(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تعديل بيانات المسودة',
      AdminLocale.en => 'Edit draft metadata',
    };
  }

  static String dataReleaseVersion(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'معرّف الإصدار',
      AdminLocale.en => 'Version label',
    };
  }

  static String dataReleaseSource(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'مصدر البيانات',
      AdminLocale.en => 'Data source',
    };
  }

  static String dataReleaseDate(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تاريخ الإصدار (YYYY-MM-DD)',
      AdminLocale.en => 'Release date (YYYY-MM-DD)',
    };
  }

  static String dataReleaseNotes(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'ملاحظات الإصدار',
      AdminLocale.en => 'Release notes',
    };
  }

  static String allReleaseStatuses(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'كل الحالات',
      AdminLocale.en => 'All statuses',
    };
  }

  static String searchDataReleases(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'ابحث بالإصدار أو المصدر',
      AdminLocale.en => 'Search version or source',
    };
  }

  static String noDataReleases(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'لا توجد إصدارات بيانات',
      AdminLocale.en => 'No data releases found',
    };
  }

  static String onlyDraftReleaseEditable(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar =>
        'هذا الإصدار ليس مسودة؛ بياناته للقراءة فقط ولا يمكن تعديلها.',
      AdminLocale.en =>
        'This release is not a draft. Its metadata is read-only.',
    };
  }

  static String releaseStatusName(AdminLocale locale, String status) {
    if (locale == AdminLocale.ar) {
      return switch (status) {
        'draft' => 'مسودة',
        'in_review' => 'قيد المراجعة',
        'approved' => 'معتمد',
        'published' => 'منشور',
        'rejected' => 'مرفوض',
        'archived' => 'مؤرشف',
        _ => status,
      };
    }
    return switch (status) {
      'draft' => 'Draft',
      'in_review' => 'In review',
      'approved' => 'Approved',
      'published' => 'Published',
      'rejected' => 'Rejected',
      'archived' => 'Archived',
      _ => status,
    };
  }

  static String invalidReleaseDate(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'أدخل التاريخ بصيغة YYYY-MM-DD',
      AdminLocale.en => 'Enter the date as YYYY-MM-DD',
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

  static String catalogCodeFormatHint(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar =>
        'إذا أُدخل الرمز، فابدأ بحرف إنجليزي كبير ثم استخدم أحرفًا كبيرة أو أرقامًا أو شرطة سفلية (_) فقط، بحد أقصى 80 حرفًا، مثل BMI_1',
      AdminLocale.en =>
        'If provided, start with an uppercase letter; use only uppercase letters, digits, and underscores (max 80 characters, e.g. BMI_1).',
    };
  }

  static String invalidCatalogCodeFormat(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar =>
        'صيغة الرمز غير صحيحة. ابدأ بحرف إنجليزي كبير واستخدم أحرفًا كبيرة أو أرقامًا أو شرطة سفلية (_) فقط، بحد أقصى 80 حرفًا.',
      AdminLocale.en =>
        'Invalid code format. Start with an uppercase letter, use only uppercase letters, digits, and underscores, and use no more than 80 characters.',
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

  static String criteria(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'المعايير',
      AdminLocale.en => 'Criteria',
    };
  }

  static String criteriaKind(AdminLocale locale, String kind) {
    if (locale == AdminLocale.ar) {
      return kind == 'nutrient' ? 'معايير المغذيات' : 'معايير المؤشرات الصحية';
    }
    return kind == 'nutrient'
        ? 'Nutrient criteria'
        : 'Health indicator criteria';
  }

  static String criteriaCreate(AdminLocale locale, String kind) {
    if (locale == AdminLocale.ar) {
      return kind == 'nutrient' ? 'إضافة معيار مغذٍ' : 'إضافة معيار مؤشر صحي';
    }
    return kind == 'nutrient'
        ? 'Create nutrient criterion'
        : 'Create indicator criterion';
  }

  static String criteriaEdit(AdminLocale locale, String kind) {
    if (locale == AdminLocale.ar) {
      return kind == 'nutrient' ? 'تعديل معيار مغذٍ' : 'تعديل معيار مؤشر صحي';
    }
    return kind == 'nutrient'
        ? 'Edit nutrient criterion'
        : 'Edit indicator criterion';
  }

  static String criteriaLabel(AdminLocale locale, String key) {
    if (locale == AdminLocale.ar) {
      return switch (key) {
        'code' => 'رمز المعيار',
        'release' => 'إصدار البيانات (مسودة)',
        'nutrient' => 'العنصر الغذائي',
        'condition' => 'الحالة الصحية',
        'stage' => 'مرحلة الحالة',
        'indicator' => 'المؤشر الصحي',
        'reference' => 'نوع المرجع الغذائي',
        'relationship' => 'العلاقة العلمية',
        'purpose' => 'الغرض',
        'minimum' => 'الحد الأدنى',
        'target' => 'القيمة المستهدفة',
        'maximum' => 'الحد الأعلى',
        'upper_limit' => 'الحد الأعلى المسموح',
        'unit' => 'الوحدة',
        'basis' => 'أساس القيمة',
        'expected_text' => 'النص المتوقع',
        'min_inclusive' => 'الحد الأدنى شامل',
        'max_inclusive' => 'الحد الأعلى شامل',
        'recommendation' => 'التوصية',
        'min_age' => 'أدنى عمر بالأشهر',
        'max_age' => 'أقصى عمر بالأشهر',
        'sex' => 'الجنس',
        'physiological_state' => 'الحالة الفسيولوجية',
        'conditions_match' => 'مطابقة الشروط',
        'applicability_conditions' => 'شروط الانطباق (JSON)',
        'exceptions' => 'الاستثناءات والتحذيرات',
        'rationale' => 'المبرر',
        'source_location' => 'موضع المعلومة في المصدر',
        'evidence_grade' => 'درجة الدليل',
        'value_kind' => 'نوع القيمة',
        'save' => 'حفظ المسودة',
        'no_criteria' => 'لا توجد معايير',
        'no_draft_releases' => 'أنشئ إصدار بيانات مسودة قبل إضافة معيار.',
        'read_only' =>
          'هذا المعيار مرتبط بإصدار غير مسودة، لذلك لا يمكن تعديله.',
        'all' => 'جميع الشروط (all)',
        'any' => 'أي شرط (any)',
        'none' => 'غير محدد',
        'female' => 'أنثى',
        'male' => 'ذكر',
        'pregnancy' => 'حمل',
        'lactation' => 'إرضاع',
        'numeric' => 'رقمي',
        'text' => 'نصي',
        'invalid_number' => 'أدخل رقمًا صالحًا',
        'invalid_integer' => 'أدخل عددًا صحيحًا غير سالب',
        'json_hint' => 'أدخل مصفوفة JSON لشروط المؤشرات؛ يمكن تركها فارغة.',
        'invalid_json_array' => 'أدخل مصفوفة JSON صالحة.',
        _ => key,
      };
    }
    return switch (key) {
      'code' => 'Criterion code',
      'release' => 'Data release (draft)',
      'nutrient' => 'Nutrient',
      'condition' => 'Health condition',
      'stage' => 'Disease stage',
      'indicator' => 'Health indicator',
      'reference' => 'Intake reference type',
      'relationship' => 'Scientific relationship',
      'purpose' => 'Purpose',
      'minimum' => 'Minimum value',
      'target' => 'Target value',
      'maximum' => 'Maximum value',
      'upper_limit' => 'Tolerable upper limit',
      'unit' => 'Unit',
      'basis' => 'Value basis',
      'expected_text' => 'Expected text',
      'min_inclusive' => 'Minimum is inclusive',
      'max_inclusive' => 'Maximum is inclusive',
      'recommendation' => 'Recommendation',
      'min_age' => 'Minimum age (months)',
      'max_age' => 'Maximum age (months)',
      'sex' => 'Sex',
      'physiological_state' => 'Physiological state',
      'conditions_match' => 'Condition matching',
      'applicability_conditions' => 'Applicability conditions (JSON)',
      'exceptions' => 'Exceptions and cautions',
      'rationale' => 'Rationale',
      'source_location' => 'Source location',
      'evidence_grade' => 'Evidence grade',
      'value_kind' => 'Value kind',
      'save' => 'Save draft',
      'no_criteria' => 'No criteria found',
      'no_draft_releases' =>
        'Create a draft data release before adding a criterion.',
      'read_only' =>
        'This criterion belongs to a non-draft release and is read-only.',
      'all' => 'All conditions',
      'any' => 'Any condition',
      'none' => 'Not specified',
      'female' => 'Female',
      'male' => 'Male',
      'pregnancy' => 'Pregnancy',
      'lactation' => 'Lactation',
      'numeric' => 'Numeric',
      'text' => 'Text',
      'invalid_number' => 'Enter a valid number',
      'invalid_integer' => 'Enter a non-negative whole number',
      'json_hint' =>
        'Enter a JSON array of indicator conditions, or leave blank.',
      'invalid_json_array' => 'Enter a valid JSON array.',
      _ => key,
    };
  }

  static String criteriaCodeHint(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar =>
        'أحرف إنجليزية كبيرة وأرقام وشرطة (-) أو سفلية (_) فقط، بحد أقصى 100 حرف.',
      AdminLocale.en =>
        'Uppercase letters, digits, hyphens, or underscores only (max 100 characters).',
    };
  }

  static String languageSettings(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'اللغة',
      AdminLocale.en => 'Language',
    };
  }

  static String languageSystem(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'حسب النظام',
      AdminLocale.en => 'System default',
    };
  }

  static String navGroup(AdminLocale locale, String key) {
    if (locale == AdminLocale.ar) {
      return switch (key) {
        'overview' => 'الرئيسية',
        'foundation' => 'المكتبة · الأساس',
        'health' => 'المكتبة · الصحة',
        'food' => 'المكتبة · الغذاء',
        'criteria' => 'المكتبة · المعايير',
        'governance' => 'المراجعة والنشر',
        'system' => 'النظام',
        _ => key,
      };
    }
    return switch (key) {
      'overview' => 'Overview',
      'foundation' => 'Library · Foundation',
      'health' => 'Library · Health',
      'food' => 'Library · Food',
      'criteria' => 'Library · Criteria',
      'governance' => 'Review & Publishing',
      'system' => 'System',
      _ => key,
    };
  }

  static String navLabel(AdminLocale locale, String key) {
    if (locale == AdminLocale.ar) {
      return switch (key) {
        'home' => 'خريطة المكتبة',
        'data_sources' => 'مصادر البيانات',
        'measurement_units' => 'وحدات القياس',
        'nutrients' => 'المغذيات',
        'food_groups' => 'المجموعات الغذائية',
        'allergens' => 'مسببات الحساسية',
        'health_conditions' => 'الحالات الصحية',
        'health_indicators' => 'المؤشرات الصحية',
        'food_items' => 'الأصناف الغذائية',
        'dishes' => 'الأطباق',
        'recipes' => 'الوصفات',
        'criteria' => 'المعايير والتوجيهات',
        'criteria_bench' => 'منصة اختبار المعايير',
        'review_queue' => 'طابور المراجعة',
        'compare_releases' => 'مقارنة إصدارين',
        'import_release' => 'استيراد دفعة',
        'data_releases' => 'إصدارات البيانات',
        'audit_events' => 'سجل التدقيق',
        'team' => 'حسابات الفريق',
        'sign_in' => 'تسجيل الدخول',
        'sign_out' => 'تسجيل الخروج',
        _ => key,
      };
    }
    return switch (key) {
      'home' => 'Library map',
      'data_sources' => 'Data sources',
      'measurement_units' => 'Measurement units',
      'nutrients' => 'Nutrients',
      'food_groups' => 'Food groups',
      'allergens' => 'Allergens',
      'health_conditions' => 'Health conditions',
      'health_indicators' => 'Health indicators',
      'food_items' => 'Food items',
      'dishes' => 'Dishes',
      'recipes' => 'Recipes',
      'criteria' => 'Criteria',
      'criteria_bench' => 'Criteria test bench',
      'review_queue' => 'Review queue',
      'compare_releases' => 'Compare releases',
      'import_release' => 'Batch import',
      'data_releases' => 'Data releases',
      'audit_events' => 'Audit log',
      'team' => 'Team accounts',
      'sign_in' => 'Sign in',
      'sign_out' => 'Sign out',
      _ => key,
    };
  }

  static String roleLabel(AdminLocale locale, String? role) {
    if (locale == AdminLocale.ar) {
      return switch (role) {
        'data_editor' => 'محرر البيانات',
        'reviewer' => 'مراجع البيانات',
        'administrator' => 'مدير النظام',
        _ => 'زائر',
      };
    }
    return switch (role) {
      'data_editor' => 'Data editor',
      'reviewer' => 'Reviewer',
      'administrator' => 'Administrator',
      _ => 'Guest',
    };
  }

  static String libraryMapSubtitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar =>
        'ترتيب الإدخال المقترح للمكتبة المرجعية؛ كل خطوة تعتمد على ما قبلها.',
      AdminLocale.en =>
        'Recommended entry order for the reference library; each step depends on the previous one.',
    };
  }

  static String libraryStepDescription(AdminLocale locale, String key) {
    if (locale == AdminLocale.ar) {
      return switch (key) {
        'data_sources' => 'تسجيل الجهات المصدرية وبيانات الاستشهاد والترخيص.',
        'measurement_units' => 'إدارة وحدات الوزن والحجم والعدد ومعاملات التحويل.',
        'nutrients' => 'إدارة فهرس المغذيات والوحدات والعلاقات الهرمية.',
        'food_groups' => 'إدارة شجرة المجموعات الغذائية الأم والفرعية.',
        'allergens' => 'إدارة فهرس مسببات الحساسية المعتمدة.',
        'health_conditions' => 'إدارة الحالات الصحية ومراحلها المرضية.',
        'health_indicators' => 'إدارة التحاليل المخبرية والعلامات الحيوية والقياسات.',
        'food_items' => 'إدارة الأصناف والقيم الغذائية والمقادير وروابط الحساسية.',
        'dishes' => 'إنشاء الأطباق المفاهيمية المرتبطة بالوصفات.',
        'recipes' => 'إدارة الوصفات والمكوّنات والحصص والأوزان الناتجة.',
        'criteria' => 'إدارة معايير المغذيات والمؤشرات ضمن إصدار المسودة.',
        'criteria_bench' => 'اختبار انطباق المعايير المعتمدة على ملفات افتراضية.',
        'review_queue' => 'عرض إصدارات البيانات التي تنتظر قرار المراجع.',
        'compare_releases' => 'مقارنة السجلات المضافة والمعدلة والمحذوفة بين إصدارين.',
        'import_release' => 'استيراد دفعة أصناف إلى إصدار مسودة داخل معاملة واحدة.',
        'data_releases' => 'إدارة دورة حياة الإصدار: مسودة، مراجعة، اعتماد، نشر.',
        'audit_events' => 'تتبع التغييرات والقرارات (للمراجع والمدير).',
        'team' => 'إنشاء وتعطيل حسابات الفريق (لمدير النظام فقط).',
        _ => '',
      };
    }
    return switch (key) {
      'data_sources' => 'Register authoritative sources, citations, and licenses.',
      'measurement_units' => 'Manage weight, volume, and count units with conversion factors.',
      'nutrients' => 'Manage nutrient catalog, units, and hierarchy.',
      'food_groups' => 'Manage parent and child food groups.',
      'allergens' => 'Manage approved allergen catalog.',
      'health_conditions' => 'Manage health conditions and disease stages.',
      'health_indicators' => 'Manage lab indicators, vitals, and measurements.',
      'food_items' => 'Manage foods, nutrient values, portions, and allergen links.',
      'dishes' => 'Create conceptual dishes linked to recipes.',
      'recipes' => 'Manage recipes, ingredients, servings, and yield weights.',
      'criteria' => 'Manage nutrient and indicator criteria inside draft releases.',
      'criteria_bench' => 'Test approved criteria applicability against virtual profiles.',
      'review_queue' => 'View data releases waiting for a reviewer decision.',
      'compare_releases' => 'Compare added, modified, and removed records between two releases.',
      'import_release' => 'Import a batch of food items into a draft release atomically.',
      'data_releases' => 'Manage release lifecycle: draft, review, approval, publish.',
      'audit_events' => 'Track changes and decisions (reviewer & admin).',
      'team' => 'Create and deactivate staff accounts (admin only).',
      _ => '',
    };
  }

  static String signOutConfirmTitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تسجيل الخروج؟',
      AdminLocale.en => 'Sign out?',
    };
  }

  static String signOutConfirmBody(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'سيتم إنهاء جلستك الحالية والعودة إلى شاشة تسجيل الدخول.',
      AdminLocale.en => 'Your current session will end and you will return to the sign-in screen.',
    };
  }

  static String cancel(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إلغاء',
      AdminLocale.en => 'Cancel',
    };
  }

  static String openMenu(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'فتح القائمة',
      AdminLocale.en => 'Open menu',
    };
  }

  static String stepBadge(AdminLocale locale, int number) {
    return switch (locale) {
      AdminLocale.ar => 'خطوة $number',
      AdminLocale.en => 'Step $number',
    };
  }

  static String reviewQueueSubtitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar =>
        'إصدارات البيانات المرسلة للمراجعة (قيد المراجعة) — تُتخذ القرارات من صفحة الإصدار مع احترام فصل المهام.',
      AdminLocale.en =>
        'Data releases submitted for review — decisions are recorded on the release screen with separation of duties.',
    };
  }

  static String reviewQueueEmpty(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'لا توجد إصدارات بيانات بانتظار المراجعة حاليًا.',
      AdminLocale.en => 'No data releases are currently awaiting review.',
    };
  }

  static String reviewQueueLoadError(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تعذر تحميل طابور المراجعة:',
      AdminLocale.en => 'Could not load review queue:',
    };
  }

  static String refresh(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تحديث',
      AdminLocale.en => 'Refresh',
    };
  }

  static String openRelease(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'فتح الإصدار',
      AdminLocale.en => 'Open release',
    };
  }

  static String inReviewStatus(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'قيد المراجعة',
      AdminLocale.en => 'In review',
    };
  }

  static String unsavedChangesTitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'لديك تغييرات غير محفوظة',
      AdminLocale.en => 'Unsaved changes',
    };
  }

  static String unsavedChangesBody(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'هل تريد مغادرة الصفحة وتجاهل التغييرات غير المحفوظة؟',
      AdminLocale.en => 'Do you want to leave and discard your unsaved changes?',
    };
  }

  static String stay(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'البقاء',
      AdminLocale.en => 'Stay',
    };
  }

  static String discard(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تجاهل التغييرات',
      AdminLocale.en => 'Discard changes',
    };
  }

  static String governanceActionLabel(AdminLocale locale, String action) {
    if (locale == AdminLocale.ar) {
      return switch (action) {
        'submit' => 'إرسال للمراجعة',
        'return_to_draft' => 'إعادة إلى المسودة',
        'review' => 'تسجيل قرار المراجعة',
        'publish' => 'نشر الإصدار',
        'archive' => 'أرشفة الإصدار',
        _ => action,
      };
    }
    return switch (action) {
      'submit' => 'Submit for review',
      'return_to_draft' => 'Return to draft',
      'review' => 'Review',
      'publish' => 'Publish',
      'archive' => 'Archive',
      _ => action,
    };
  }

  static String governanceConfirmTitle(AdminLocale locale, String action) {
    if (locale == AdminLocale.ar) {
      return switch (action) {
        'submit' => 'إرسال الإصدار للمراجعة؟',
        'return_to_draft' => 'إعادة الإصدار إلى المسودة؟',
        'publish' => 'نشر الإصدار نهائيًا؟',
        'archive' => 'أرشفة الإصدار؟',
        _ => 'تأكيد الإجراء',
      };
    }
    return switch (action) {
      'submit' => 'Submit release for review?',
      'return_to_draft' => 'Return release to draft?',
      'publish' => 'Publish release permanently?',
      'archive' => 'Archive release?',
      _ => 'Confirm action',
    };
  }

  static String governanceConfirmBody(AdminLocale locale, String action) {
    if (locale == AdminLocale.ar) {
      return switch (action) {
        'submit' => 'بعد الإرسال للمراجعة لن تتمكن من تعديل بيانات المسودة حتى صدور قرار المراجع.',
        'return_to_draft' => 'سيعود الإصدار إلى حالة المسودة لتعديل البيانات وإعادة التحقق.',
        'publish' => 'النشر نهائي ويقفل الإصدار ليصبح غير قابل للتعديل عبر الواجهات.',
        'archive' => 'ستُؤرشف نسخة الإصدار مع إبقائها متاحة للتتبع التاريخي والتدقيق.',
        _ => 'هل تريد متابعة تنفيذ هذا الإجراء؟',
      };
    }
    return switch (action) {
      'submit' => 'Once submitted, this draft cannot be edited until a reviewer records a decision.',
      'return_to_draft' => 'This release will return to draft status for edits and re-validation.',
      'publish' => 'Publishing is final and locks this release against further edits.',
      'archive' => 'This release will be archived while remaining available for audit history.',
      _ => 'Do you want to continue with this action?',
    };
  }

  static String confirm(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'تأكيد',
      AdminLocale.en => 'Confirm',
    };
  }

  static String dashboardKpi(AdminLocale locale, String key) {
    if (locale == AdminLocale.ar) {
      return switch (key) {
        'food_items' => 'الأصناف الغذائية',
        'recipes' => 'الوصفات',
        'criteria' => 'السجلات المعيارية',
        'data_releases' => 'الإصدارات',
        'pending_reviews' => 'مراجعات معلقة',
        'users' => 'المستخدمون',
        _ => key,
      };
    }
    return switch (key) {
      'food_items' => 'Food items',
      'recipes' => 'Recipes',
      'criteria' => 'Criteria',
      'data_releases' => 'Data releases',
      'pending_reviews' => 'Pending reviews',
      'users' => 'Users',
      _ => key,
    };
  }

  static String dashboardQualityTitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'مؤشرات جودة البيانات',
      AdminLocale.en => 'Data quality indicators',
    };
  }

  static String dashboardQualityLabel(AdminLocale locale, String key) {
    if (locale == AdminLocale.ar) {
      return switch (key) {
        'nutrients' => 'اكتمال قيم المغذيات للأصناف',
        'portions' => 'أصناف بمقادير منزلية',
        'allergens' => 'أصناف بحالة حساسية موثقة',
        _ => key,
      };
    }
    return switch (key) {
      'nutrients' => 'Food items with nutrient values',
      'portions' => 'Food items with portions',
      'allergens' => 'Food items with documented allergens',
      _ => key,
    };
  }

  static String dashboardNeedsActionTitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'يحتاج عملًا',
      AdminLocale.en => 'Needs attention',
    };
  }

  static String dashboardActionLabel(AdminLocale locale, String key) {
    if (locale == AdminLocale.ar) {
      return switch (key) {
        'missing_nutrients' => 'أصناف تنقصها قيم مغذيات',
        'missing_allergens' => 'أصناف بلا معلومات حساسية موثقة',
        'pending_reviews' => 'إصدارات بانتظار المراجعة',
        _ => key,
      };
    }
    return switch (key) {
      'missing_nutrients' => 'Food items missing nutrient values',
      'missing_allergens' => 'Food items missing allergen documentation',
      'pending_reviews' => 'Data releases awaiting review',
      _ => key,
    };
  }

  static String teamNotice(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar =>
        'لا يُحذف أي حساب نهائيًا؛ تُوقَف الحسابات أو تُغلق مع إبطال الجلسات النشطة. لا يوجد دور أخصائي تغذية في هذا الإصدار.',
      AdminLocale.en =>
        'Accounts are never hard-deleted; suspending or closing revokes active sessions. There is no nutritionist role in this release.',
    };
  }

  static String teamCreateTitle(AdminLocale locale) {
    return switch (locale) {
      AdminLocale.ar => 'إنشاء حساب فريق',
      AdminLocale.en => 'Create staff account',
    };
  }

  static String teamFullName(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الاسم الكامل' : 'Full name';

  static String teamEmail(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'البريد الإلكتروني' : 'Email';

  static String teamRole(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الدور (واحد فقط)' : 'Role (single)';

  static String teamPassword(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'كلمة المرور (8 أحرف على الأقل)' : 'Password (min 8 chars)';

  static String teamSuspend(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'إيقاف' : 'Suspend';

  static String teamReactivate(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'إعادة تفعيل' : 'Reactivate';

  static String teamClose(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'إغلاق الحساب' : 'Close account';

  static String teamStatusLabel(AdminLocale locale, String status) {
    if (locale == AdminLocale.ar) {
      return switch (status) {
        'active' => 'نشط',
        'suspended' => 'موقوف',
        'closed' => 'مغلق',
        'pending' => 'معلّق',
        _ => status,
      };
    }
    return switch (status) {
      'active' => 'Active',
      'suspended' => 'Suspended',
      'closed' => 'Closed',
      'pending' => 'Pending',
      _ => status,
    };
  }

  static String teamStatusConfirmBody(AdminLocale locale, String name) {
    return switch (locale) {
      AdminLocale.ar => 'سيتم تحديث حالة حساب "$name" وإبطال جلساته عند الإيقاف أو الإغلاق.',
      AdminLocale.en => 'This updates "$name"\'s account status and revokes sessions when suspended or closed.',
    };
  }

  static String auditExport(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تصدير السجل' : 'Export log';

  static String auditExportTitle(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تصدير سجل التدقيق' : 'Export audit log';

  static String auditExportCopied(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'تم نسخ بيانات التصدير إلى الحافظة.'
          : 'Export data copied to clipboard.';

  static String auditCopy(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'نسخ' : 'Copy';

  static String auditNoEvents(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'لا توجد أحداث تدقيق.' : 'No audit events.';

  static String changePassword(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تغيير كلمة المرور' : 'Change password';

  static String currentPassword(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'كلمة المرور الحالية' : 'Current password';

  static String newPassword(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'كلمة المرور الجديدة' : 'New password';

  static String confirmNewPassword(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تأكيد كلمة المرور الجديدة' : 'Confirm new password';

  static String passwordChangedMessage(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'تم تغيير كلمة المرور وإنهاء جميع الجلسات. سجّل الدخول مجددًا.'
          : 'Password changed and all sessions revoked. Please sign in again.';

  static String passwordValidationError(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'أدخل كلمة المرور الحالية وكلمة مرور جديدة متطابقة (8 أحرف على الأقل).'
          : 'Enter your current password and a matching new password (at least 8 characters).';

  static String compareBaseRelease(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الإصدار الأساس' : 'Base release';

  static String compareTargetRelease(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الإصدار المقارن' : 'Target release';

  static String compareAction(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تشغيل المقارنة' : 'Run comparison';

  static String compareAdded(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'مضاف' : 'Added';

  static String compareModified(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'معدّل' : 'Modified';

  static String compareRemoved(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'محذوف' : 'Removed';

  static String compareEmpty(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'لا توجد فروق بين الإصدارين.'
          : 'No differences found between the two releases.';

  static String compareSelectDifferent(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'اختر إصدارين مختلفين من نفس المصدر.'
          : 'Select two different releases from the same source.';

  static String benchNotice(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'يقيّم هذا الاختبار المعايير المعتمدة فقط ضمن الإصدارات المنشورة دون افتراض القيم المفقودة.'
          : 'Evaluates approved criteria from published releases only, without assuming missing values.';

  static String benchAgeMonths(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'العمر بالأشهر (اختياري)' : 'Age in months (optional)';

  static String benchSex(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الجنس' : 'Sex';

  static String benchPhysiologicalState(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الحالة الفسيولوجية' : 'Physiological state';

  static String benchRun(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تشغيل الاختبار' : 'Run evaluation';

  static String benchApplicable(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'منطبق' : 'Applicable';

  static String benchNotApplicable(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'غير منطبق' : 'Not applicable';

  static String benchUnknown(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'غير معلوم' : 'Unknown';

  static String benchEmpty(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'لا توجد معايير معتمدة في إصدار منشور حاليًا.'
          : 'No approved criteria exist in published releases yet.';

  static String importNotice(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'الاستيراد عملية واحدة (Transaction): تنجح جميع الصفوف معًا أو لا يتغير شيء.'
          : 'Batch import is atomic: all rows succeed together or nothing changes.';

  static String importDraftRelease(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'إصدار المسودة المستهدف' : 'Target draft release';

  static String importNoDrafts(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'لا توجد إصدارات مسودة متاحة للاستيراد.'
          : 'No draft releases are available for import.';

  static String importJsonLabel(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'بيانات الأصناف (مصفوفة JSON)' : 'Food items batch (JSON array)';

  static String importRun(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'استيراد والتحقق' : 'Validate & import';

  static String importSuccess(AdminLocale locale, int count) =>
      locale == AdminLocale.ar
          ? 'تم استيراد $count صنفًا بنجاح.'
          : 'Successfully imported $count food items.';

  static String importInvalidJson(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'أدخل مصفوفة JSON صالحة للأصناف.'
          : 'Enter a valid JSON array of food items.';

  static String importBlockingErrors(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'أخطاء مانعة للاستيراد:' : 'Blocking errors:';

  static String importWarnings(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تنبيهات:' : 'Warnings:';

  static String toolbarSearch(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'بحث...' : 'Search...';

  static String toolbarClearSearch(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'مسح البحث' : 'Clear search';

  static String toolbarFilters(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الفلاتر' : 'Filters';

  static String toolbarSort(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الترتيب' : 'Sort';

  static String toolbarAscending(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تصاعدي' : 'Ascending';

  static String toolbarDescending(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تنازلي' : 'Descending';

  static String toolbarLargeCards(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'بطاقات كبيرة' : 'Large cards';

  static String toolbarCompactCards(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'بطاقات مدمجة' : 'Compact cards';

  static String toolbarTable(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'جدول' : 'Table';

  static String toolbarClearAll(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'مسح البحث والفلاتر' : 'Clear search and filters';

  static String toolbarActions(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'خيارات الشريط' : 'Toolbar actions';

  static String filterAll(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الكل' : 'All';

  static String filterDone(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تم' : 'Done';

  static String filterClear(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'مسح' : 'Clear';

  static String dataSourceSortName(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الاسم' : 'Name';

  static String dataSourceColumnCode(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الرمز' : 'Code';

  static String dataSourceColumnYear(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'السنة' : 'Year';

  static String dataSourceResultsCount(AdminLocale locale, int count) =>
      locale == AdminLocale.ar ? 'النتائج: $count' : 'Results: $count';

  static String dataSourceEmpty(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'لا توجد مصادر مطابقة للبحث أو الفلاتر.'
          : 'No data sources match the current search or filters.';

  static String commonEdit(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تعديل' : 'Edit';

  static String commonDelete(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'حذف' : 'Delete';

  static String commonActive(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'نشط' : 'Active';

  static String commonInactive(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'معطّل' : 'Inactive';

  static String commonStatus(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الحالة' : 'Status';

  static String commonConfirmDeleteTitle(AdminLocale locale, String item) =>
      locale == AdminLocale.ar ? 'حذف "$item"؟' : 'Delete "$item"?';

  static String commonConfirmDeleteBody(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'هل أنت متأكد من حذف هذا السجل؟ لا يمكن التراجع إذا لم يكن مرتبطًا بسجلات أخرى.'
          : 'Are you sure you want to delete this record? Linked records cannot be deleted.';

  static String commonSave(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'حفظ' : 'Save';

  static String commonSaving(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'جارٍ الحفظ...' : 'Saving...';

  static String commonArabicName(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الاسم بالعربية' : 'Arabic name';

  static String commonEnglishName(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الاسم بالإنجليزية' : 'English name';

  static String commonDescription(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'الوصف' : 'Description';

  static String commonDisplayOrder(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'ترتيب العرض' : 'Display order';

  static String exportLibraryJson(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تصدير المكتبة JSON' : 'Export library JSON';

  static String exportLibraryJsonTitle(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تصدير المكتبة (JSON)' : 'Library export (JSON)';

  static String exportLibraryJsonCopied(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'تم نسخ ملف المكتبة JSON إلى الحافظة.'
          : 'Library JSON copied to clipboard.';

  static String exportLibraryJsonError(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'تعذر تصدير المكتبة:'
          : 'Could not export library:';

  static String exportSavePathLabel(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'مسار حفظ الملف' : 'Save file path';

  static String exportSavePathLabelWeb(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'اسم الملف للتنزيل' : 'Download file name';

  static String exportBrowse(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تصفح' : 'Browse';

  static String exportDownload(AdminLocale locale) =>
      locale == AdminLocale.ar ? 'تنزيل / حفظ' : 'Download / Save';

  static String exportSavedSuccess(AdminLocale locale, String target) =>
      locale == AdminLocale.ar
          ? 'تم حفظ/تنزيل الملف: $target'
          : 'File saved/downloaded: $target';

  static String exportSaveError(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'تعذر حفظ/تنزيل الملف:'
          : 'Could not save/download file:';

  static String exportWebBrowseHint(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'في المتصفح، يحدد المتصفح مجلد التنزيل تلقائيًا. يمكنك تعديل اسم الملف ثم الضغط على «تنزيل / حفظ».'
          : 'In the browser, your browser controls the download folder. You can edit the file name and click Download / Save.';

  static String exportQuickDownload(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'تنزيل سريع إلى المسار المحفوظ'
          : 'Quick download to saved path';

  static String exportInvalidPath(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'مسار الحفظ غير صالح. تحقق من المسار وأعد المحاولة.'
          : 'Invalid save path. Please check the path and try again.';

  static String exportPathRequired(AdminLocale locale) =>
      locale == AdminLocale.ar
          ? 'حدد مسار الحفظ أولًا عبر مربع النص أو زر «تصفح».'
          : 'Please specify a save path using the text field or Browse button.';
}
