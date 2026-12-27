# دليل الحفاظ على الهيئة الحالية، الخطوط، الثيم الداكن، ودعم العربية والإنجليزية

هذا الدليل يضمن أن تطوير هيكلية الواجهات **لا يغيّر الهوية البصرية الحالية** للتطبيق.

---

## 1. الحفاظ على الثيم والألوان
المصادر المعتمدة في `NutriHealth-Plan/frontend/admin/lib/config/theme/`:
- `admin_theme.dart`
- `admin_tokens.dart`
- `admin_color_palette.dart`
- `admin_theme_settings.dart`
- `shared_preferences_admin_theme_settings_store.dart`

### قواعد إلزامية:
1. **لا تُدخل أي ألوان ثابتة (`Color(0x...)` أو `Colors.white` / `Colors.grey`)** داخل الشاشات الجديدة أو المعدّلة.
2. استخدم دائمًا ألوان الثيم الحالي:
   - الخلفية: `Theme.of(context).scaffoldBackgroundColor`
   - البطاقات والأسطح: `colorScheme.surface` أو `AdminSurfaceCard`
   - التمييز والعنصر النشط: `colorScheme.primaryContainer` و`colorScheme.onPrimaryContainer`
   - النصوص الأساسية والثانوية: `colorScheme.onSurface` و`colorScheme.onSurfaceVariant`
   - الحدود والفواصل: `colorScheme.outlineVariant`
   - الأخطاء: `colorScheme.error` و`colorScheme.onError`
3. اختبر كل شاشة جديدة في **الوضع الداكن (`Brightness.dark`)** والوضع الفاتح (`Brightness.light`) مع التأكد من وضوح التباين في اللوحات الأربع (`forest`, `ocean`, `violet`, `terracotta`).
4. أبقِ `ThemeMode.system` و`AdminColorPalette.forest` كخيارات افتراضية كما هي حاليًا، دون كسر حفظ تفضيلات المستخدم في `shared_preferences`.

---

## 2. الحفاظ على الخطوط والقياسات (`Typography`)
- **لا تضف خطوطًا جديدة** من Google Fonts أو أي خط مستورد من النموذج الأولي (مثل `Playpen Sans Arabic`).
- استخدم مقاييس `AdminTheme._textTheme` الموجودة:
  - عناوين الصفحات: `headlineMedium` / `headlineSmall`
  - عناوين المجموعات داخل الشريط الجانبي: `labelSmall` أو `labelMedium` بلون `colorScheme.onSurfaceVariant`
  - عناصر القائمة والأزرار: `labelLarge`
  - الجداول والنصوص العامة: `bodyMedium` / `bodySmall`
- حافظ على أنصاف الأقطار والمسافات من `AdminTokens` (`radiusCard`, `radiusInput`, `radiusDialog`, `spacingXs`..`spacingXl`).

---

## 3. دعم اللغتين العربية والإنجليزية (`ar` / `en`)
حالة الدعم الحالية:
- `AdminApp` يدعم أصلًا `supportedLocales: const [Locale('en'), Locale('ar')]` مع `GlobalMaterialLocalizations` و`GlobalWidgetsLocalizations` و`GlobalCupertinoLocalizations`.
- `AdminStrings` موجود ويحتوي على `enum AdminLocale { ar, en }`.
- ينقصه حاليًا: **متحكم لغة ديناميكي (`AdminLocaleSettingsController`)** يُحفظ محليًا ويسمح للمستخدم بالتبديل بين `العربية` / `English` / `حسب النظام` من الشريط العلوي (بنفس أسلوب `AdminThemeSettingsController`).

### قواعد كتابة الواجهات ثنائية اللغة:
1. أضف كل تسمية أو عنوان أو رسالة خطأ أو تلميح أو زر جديد داخل `AdminStrings` (بنسختي `ar` و`en`).
2. اشتق اللغة داخل `build()` من:
   ```dart
   final locale = Localizations.localeOf(context).languageCode == 'ar'
       ? AdminLocale.ar
       : AdminLocale.en;
   ```
3. استخدم دائمًا خصائص التخطيط المستجيبة للاتجاه (`RTL` / `LTR`):
   - `EdgeInsetsDirectional` بدل `EdgeInsets.only(left/right)`
   - `AlignmentDirectional` بدل `Alignment.centerLeft/centerRight`
   - `BorderDirectional` / `BorderRadiusDirectional`
   - `CrossAxisAlignment.start` / `TextAlign.start`
4. للرموز والأكواد (مثل `F001`, `ENERC`, `AUTH-09`, البريد الإلكتروني): اعرضها بـ `Directionality(textDirection: TextDirection.ltr, ...)` حتى تبقى واضحة داخل الواجهة العربية.
5. عند عرض أي أيقونة سهم/عودة، استخدم الأيقونات التلقائية الاتجاه (`Icons.arrow_back` أو `Icons.chevron_right` في Material فهي تنعكس تلقائيًا مع `RTL`، وتجنب عكسها يدويًا).

---

## 4. المكونات المشتركة
قبل إنشاء أي Widget جديد، تحقق من وجود بديل في:
- `NutriHealth-Plan/frontend/admin/lib/shared/widgets/admin/design_system.dart`
- `NutriHealth-Plan/frontend/admin/lib/shared/widgets/admin/smart_data_toolbar.dart`
