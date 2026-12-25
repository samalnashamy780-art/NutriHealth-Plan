# سياق المشروع

آخر تحديث: 2026-12-24

## الملخص

منصة لإدارة البيانات الغذائية والصحية، تتكون من قاعدة بيانات MariaDB، وواجهة API باستخدام Laravel 13، وتطبيق إدارة مكتبي/ويب باستخدام Flutter. تطبيق الهاتف وقاعدة بياناته المحلية مذكوران في النماذج المعمارية فقط، وهما خارج نطاق التنفيذ الحالي.

- آخر شريحة مكتملة: P9، النطاق الأساسي الموافق عليه لمحرك حساب التغذية وتقييم المعايير. الشريحة P8 (كتالوج المعايير ومحرراتها) مكتملة أيضًا. بدأ P10 بشريحة API صغيرة لإنشاء الخطط كمسودات وعرض الخطط المملوكة للعضو.
- P9 يدعم تحويل الوحدات والمقادير، وحساب مغذيات الأطعمة والوصفات والحصص، وعوامل طاقة يمررها المستدعي، وتقييم المعايير بمنطق ثلاثي القيم. لا يخترع بيانات مرجعية، ويتعامل مع البيانات الناقصة كمجهولة.
- ما زالت مراحل أخرى قيد التنفيذ. P10 قيد التنفيذ؛ شريحة API الحالية لا تشمل الوجبات أو عناصرها أو التتبع. راجع متتبع المراحل في [PROJECT_PROGRESS.md](PROJECT_PROGRESS.md) و[PROJECT_PROGRESS_AR.md](PROJECT_PROGRESS_AR.md) قبل اختيار العمل التالي.
- آخر commit الذي تم التحقق منه وقت المراجعة: `c415f14` (`Record P8 and P9 verification closure`)، رُفع بنجاح إلى `origin/main`. الفرع نظيف ومتزامن؛ التحقق اللاحق يؤكد الالتزامات اللاحقة في `git log` عند الحاجة.

## الملفات والمسارات الأساسية

### المتطلبات والمعمارية والتقدم

- [README.md](README.md): مدخل المستودع.
- [PROJECT_PROGRESS.md](PROJECT_PROGRESS.md) و[PROJECT_PROGRESS_AR.md](PROJECT_PROGRESS_AR.md): حالة المراحل والاختبارات والتكامل والقرارات المؤجلة.
- [Docs/منظومة إدارة النظام الغذائي.md](Docs/منظومة%20إدارة%20النظام%20الغذائي.md): المتطلبات العربية القابلة للتحرير؛ ملفات PDF مرجعية ولم تُحدّث.
- [Docs/PROJECT_TREE.md](Docs/PROJECT_TREE.md): الهيكل المقترح لواجهة Laravel.
- [C4/](C4/): نماذج النظام والحاويات والمكونات.
- [nutrition_platform_schema_v1_9_final.sql](nutrition_platform_schema_v1_9_final.sql): مخطط SQL مرجعي؛ لا تشغّله دون تكييفه.

### الخلفية

- [backend/](backend/): تطبيق Laravel 13.
- [backend/app/Services/Nutrition/](backend/app/Services/Nutrition/): حساب التحويلات والوزن والقيم الغذائية والوصفات والطاقة.
- [backend/app/Services/Criteria/](backend/app/Services/Criteria/): انطباق المعايير وتقييمها.
- [backend/tests/Unit/NutritionEngineTest.php](backend/tests/Unit/NutritionEngineTest.php): اختبارات المحرك المركزة.
- [backend/docs/calculation-engine.md](backend/docs/calculation-engine.md): عقد الحساب وحدود النطاق.
- [backend/routes/](backend/routes/) و[backend/docs/](backend/docs/): مسارات API وعقودها ووثائقها.

### تطبيق الإدارة

- [frontend/admin/](frontend/admin/): تطبيق Flutter.
- [frontend/admin/lib/app/admin/admin_router.dart](frontend/admin/lib/app/admin/admin_router.dart): التوجيه وحقن اعتماديات شاشات الإدارة.
- [frontend/admin/lib/features/admin/criteria/](frontend/admin/lib/features/admin/criteria/): مستودع وقوائم ومحررات المعايير.
- [frontend/admin/lib/config/localization/admin_strings.dart](frontend/admin/lib/config/localization/admin_strings.dart): نصوص الواجهة العربية والإنجليزية.
- [frontend/admin/README.md](frontend/admin/README.md): تشغيل API وFlutter Web وروابط الصفحات.

## التشغيل والاختبارات

نفّذ الأوامر من PowerShell. إصدار PHP المستقل للمشروع هو PHP 8.5؛ لا تستبدل PHP الخاص بـXAMPP.

### Laravel

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\backend'
$PhpHome = "$env:LOCALAPPDATA\Programs\PHP\8.5"
$env:PATH = "$PhpHome;$env:PATH"
php artisan test
php artisan test --filter=NutritionEngineTest
php "$PhpHome\composer.phar" exec pint -- --test
```

### Flutter

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\frontend\admin'
flutter test
flutter analyze
flutter build web
```

### معاينة Flutter Web مع API

تشغيل MariaDB/XAMPP مطلوب فقط إن لم تكن الخدمة تعمل. للمعاينة التفاعلية، قاعدة التطبيق هي `nutrition_platform`؛ أما الاختبارات فتستخدم قاعدة منفصلة `nutrition_platform_test`.

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\backend'
$env:DB_CONNECTION = 'mysql'
$env:DB_DATABASE = 'nutrition_platform'
$env:DB_URL = ''
& 'C:\Users\User\AppData\Local\Programs\PHP\8.5\php.exe' artisan serve --host=127.0.0.1 --port=8000
```

في نافذة PowerShell أخرى:

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\frontend\admin'
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5300 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

افتح `http://127.0.0.1:5300`. لا توجّه المعاينة إلى قاعدة الاختبار؛ اختبارات `RefreshDatabase` تعيد إنشاء جداولها. لا تشغّل `migrate:fresh` ولا تزرع بيانات في قاعدة التطبيق دون إذن صريح. لا تضع كلمات مرور أو أسرارًا في ملفات المشروع.

## أحدث نتائج التحقق والملاحظات

- P8: اجتازت اختبارات Flutter الـ67، و`flutter analyze`، و`flutter build web`، وPint. اختبارات Laravel المركزة: 3 اختبارات / 43 تحققًا. فُحص OpenAPI 3.0.3: 50 مسارًا، 87 عملية، و493 مرجعًا محليًا محلولًا. تحقق التكامل الحي باستخدام بيانات اصطناعية في قاعدة الاختبار فقط.
- P9: اجتازت 16 حالة اختبار مركزة للمحرك، وكذلك مجموعة من 29 اختبارًا للمحرك واختبارات API المجاورة؛ واجتاز Pint. لا توجد واجهة HTTP للمحرك ولا بيانات مرجعية موثوقة مضافة.
- أُغلقت بوابات تحقق P8/P9 في تشغيل لاحق: مجموعة Laravel المركزة لـP8/P9 اجتازت 19 اختبارًا / 82 تحققًا، وFlutter `analyze` بلا مشكلات، وجميع اختبارات Flutter الـ67 ناجحة، وبناء Web ناجح.
- P10 البداية: `NutritionPlansApiTest` اجتاز 4 اختبارات / 27 تحققًا، وPint وفحص تسجيل المسارات ناجحان. أضيفت عمليات إنشاء مسودة وسرد/قراءة ضمن ملكية العضو، مع عقد OpenAPI. امتدت الشريحة إلى CRUD الوجبات والعناصر المتداخلة؛ اجتاز `PlanMealsApiTest` 3 اختبارات / 18 تحققًا. لا يوجد حقل بالمخطط يميز اليدوي من المولد؛ والتكامل الحي لم يُنفذ بعد.
- في 2026-12-24 أُعيدت إنشاء قاعدة الاختبار `nutrition_platform_test` بطلب المستخدم، ثم شُغّل الـseeder الاصطناعي المحروس بنجاح. تم التحقق من 2 مستخدمين اصطناعيين ومصدر واحد وعنصرَي طعام وخطة واحدة. لم تُزرع قاعدة التطبيق `nutrition_platform`.
- أُصلح اختبار `FoodPortionsApiTest` ليتحقق من وجود وحدة القياس المنشأة ضمن نتائج lookup بدل افتراض أنها أول عنصر؛ القائمة مرتبة حسب رمز الوحدة، وقد تحتوي مسبقًا على بيانات اصطناعية. بعد تشغيل المستخدم MariaDB، نجح `php artisan test --filter=FoodPortionsApiTest` (5 اختبارات / 51 تحققًا). اجتاز Pint وفحص `git diff --check`. كانت المحاولة الأولى قبل تشغيل MariaDB قد فشلت باتصال مرفوض (`SQLSTATE[HY000] [2002]`).
- حدود مؤجلة بقرار المشروع: CAL-08 توازن المجموعات وCAL-11 الأهداف الفردية؛ CAL-03 يحتاج حقل نسبة الجزء المأكول غير الموجود في المخطط؛ عوامل CAL-07 يمررها المستدعي لعدم اعتماد مجموعة عوامل؛ وحفظ اللقطات CAL-12 ضمن P10.
- التحقق الحي لروابط الحساسية مؤجل حتى تتوفر بيانات طعام موثوقة ضمن إصدار مسودة. لا تختلق بيانات غذائية أو صحية مرجعية.
- مراجعة حالة Git الأخيرة: فرع `main` متتبع لـ`origin/main`، والفحص الأخير كان نظيفًا ومتزامنًا (`0 0`). لا توجد ملفات مؤقتة أو backups ظاهرة في مراجعة النظافة السطحية.
