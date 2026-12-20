# Nutrition Platform Admin

Standalone Flutter desktop and web-preview application for staff administration.
The project follows Presentation -> Domain -> Data -> Core boundaries.

## Implemented interfaces

- Sign-in and session handling.
- Measurement-unit list, create/update, and CSV import.
- Food-group list and management.
- Dish list and management.
- Food-item list and editor, including draft-only food-portion management.
- Shared Material 3 light/dark theme, status badges, page headers, cards, and
  dialogs.

These slices have Laravel API repositories and endpoints. Live browser-to-API
verification still depends on the local Laravel server and database being
available.

## Browser preview

Visual Studio's Windows C++ workload is not needed to preview the web target.
From PowerShell:

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\frontend\admin'
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5300 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Open `http://127.0.0.1:5300`. The Laravel API must be reachable at
`http://127.0.0.1:8000/api/v1`; staff data operations also require a valid
authenticated account. The browser build uses a browser-compatible HTTP client.
CSV import from a local filesystem path is supported only in desktop builds;
browser file-picker upload is not implemented yet.

The browser build was verified with `flutter build web`.

The route list and the bilingual interface design reference are maintained in
[`UI_DESIGN_SYSTEM.md`](../../Docs/Admin/UI_DESIGN_SYSTEM.md) and
[`UI_DESIGN_SYSTEM_AR.md`](../../Docs/Admin/UI_DESIGN_SYSTEM_AR.md).
Source provenance for adapted references is recorded in [`SOURCES.txt`](SOURCES.txt).

## Validate

```powershell
flutter analyze
flutter test
```

Native Windows packaging remains deferred until the Visual Studio C++ desktop
toolchain is installed:

```powershell
flutter build windows
```
