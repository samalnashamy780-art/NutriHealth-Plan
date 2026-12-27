# خريطة الشاشات والمسارات والأدوار والـ API

هذا الملف يربط بين مجموعات الهيكلية المقترحة وبين ما هو موجود فعليًا في:
- **Flutter Admin**: `NutriHealth-Plan/frontend/admin/lib/app/admin/admin_router.dart`
- **Laravel API**: `NutriHealth-Plan/backend/routes/api/v1/`
- **الأدوار**: `NutriHealth-Plan/backend/config/roles.php`

---

## 1. الأدوار المعتمدة
| المعرّف في API / `SessionStore` | المسمى العربي | المسمى الإنجليزي |
|---|---|---|
| `data_editor` | محرر البيانات | Data Editor |
| `reviewer` | مراجع البيانات | Reviewer |
| `administrator` | مدير النظام | Administrator |

> ملاحظة: لا يوجد دور لأخصائي التغذية في هذا الإصدار (`AUTH-12`).

---

## 2. تجميع القائمة الجانبية ومسارات GoRouter

| المجموعة | الشاشة (عربي / إنجليزي) | مسار Flutter الحالي/المقترح | مسار Laravel API | الأدوار المسموح لها (قراءة) | الحالة |
|---|---|---|---|---|---|
| **الدخول** | تسجيل الدخول / Sign in | `/login` | `POST /auth/login`, `POST /auth/logout`, `GET /auth/account` | الكل (عام للدخول) | جاهز |
| **الرئيسية** | المؤشرات / Dashboard | `/` | *(يحتاج API تجميعي لاحقًا)* | الكل | مبدئي (UI-04 / UI-07) |
| **الرئيسية** | خريطة المكتبة / Library map | `/library-map` | *(يحتاج API إحصاءات لاحقًا)* | الكل | UI-04 |
| **المكتبة · الأساس** | مصادر البيانات / Data sources | `/data-sources` | `/governance/data-sources` | `data_editor`, `reviewer`, `administrator` | جاهز |
| **المكتبة · الأساس** | وحدات القياس / Measurement units | `/measurement-units` | `/reference/measurement-units` | الكل | جاهز |
| **المكتبة · الأساس** | المغذيات / Nutrients | `/nutrients` | `/reference/nutrients` | الكل | جاهز |
| **المكتبة · الأساس** | المجموعات الغذائية / Food groups | `/food-groups` | `/reference/food-groups` | الكل | جاهز |
| **المكتبة · الصحة** | مسببات الحساسية / Allergens | `/allergens` | `/reference/allergens` | الكل | جاهز |
| **المكتبة · الصحة** | الحالات الصحية / Health conditions | `/health-conditions` | `/medical/health-conditions` + `/medical/disease-stages` | الكل | جاهز |
| **المكتبة · الصحة** | المؤشرات الصحية / Health indicators | `/health-indicators` | `/medical/health-indicators` | الكل | جاهز |
| **المكتبة · الغذاء** | الأصناف الغذائية / Food items | `/food-items` | `/reference/food-items` (+ `portions`, `nutrient-values`, `allergens`) | الكل | جاهز |
| **المكتبة · الغذاء** | الأطباق / Dishes | `/dishes` | `/reference/dishes` | الكل | جاهز |
| **المكتبة · الغذاء** | الوصفات / Recipes | `/recipes` | `/recipes` | الكل | جاهز |
| **المكتبة · المعايير** | المعايير والتوجيهات / Criteria | `/criteria` | `/criteria/nutrient` + `/criteria/indicator` | الكل | جاهز |
| **المراجعة والنشر** | طابور المراجعة / Review queue | `/review-queue` *(جديد)* | `GET /governance/data-releases` (تصفية `in_review`) | الكل | UI-06 |
| **المراجعة والنشر** | إصدارات البيانات / Data releases | `/data-releases` | `/governance/data-releases` (+ `submit`, `validation`, `review`, `return-to-draft`, `publish`, `archive`) | الكل (`publish`/`review` للمراجع والمدير، `archive` للمدير) | API جاهز / UI-06 |
| **النظام** | سجل التدقيق / Audit log | `/audit-events` | `/audit/events` | `reviewer`, `administrator` فقط | جاهز |
| **النظام** | حسابات الفريق / Team accounts | `/team` *(مستقبلي)* | *(فارغ: `staff/team.php`)* | `administrator` فقط | UI-08 |

---

## 3. نقاط تكييف الحقول مع `nutrition_platform_schema_v1_9_final.sql`

| الجدول | ما في النموذج الأولي | الواقع في قاعدة البيانات المعتمدة |
|---|---|---|
| `food_items` | الرمز، الاسم، المجموعة، النوع، الجزء المأكول % | `food_code`, `name_ar`, `name_en`, `food_group_id`, `description`, `data_release_id`, `is_active` (بلا نوع أو جزء مأكول) |
| `food_allergens` | يحتوي / قد يحتوي / مشتق من / فُحص ولا يوجد | `contains`, `may_contain`, `derived_from` فقط |
| `health_conditions` | ICD، مراحل نصية، تقييد السوائل | `condition_code`, `name_ar`, `name_en`, `condition_category`, `description`, `is_active` + جدول `disease_stages` منفصل |
| `dishes` | الرمز، الاسم، التصنيف، الوصف | `dish_code`, `name_ar`, `name_en`, `description`, `is_active` (بلا تصنيف) |
| `recipes` | عدد الحصص، الوزن الناتج، زمن تحضير/طهي، خطوات | `recipe_title_ar`, `recipe_title_en`, `version_no`, `yield_servings`, `yield_weight_g`, `preparation_text`, `data_release_id`, `approval_status`, `is_active` (بلا أزمنة) |
| `nutrient_criteria` و`indicator_criteria` | جدول موحد + جدول `stdrefs` + تواريخ صلاحية لكل معيار | جدولان منفصلان، والمرجع/الصلاحية يُداران على مستوى `data_sources` و`data_releases` |
| `data_releases` | `draft` / `review` / `approved` / `published` / `rejected` | `draft`, `in_review`, `approved`, `published`, `rejected`, `archived` |
