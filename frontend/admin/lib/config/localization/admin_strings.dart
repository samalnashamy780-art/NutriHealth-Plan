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
}
