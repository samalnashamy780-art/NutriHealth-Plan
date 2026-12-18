# admin

Nutrition Platform administration application foundation.

## Scope

This standalone Flutter project contains only the wire-independent administration shell:

- application bootstrap;
- GoRouter navigation shell;
- Material 3 light/dark themes;
- English and Arabic foundation strings;
- dependency composition root;
- abstract session, connectivity, and API consumer contracts;
- pure-Dart shared result type.

It deliberately contains no Laravel API integration, routes, DTOs, request/response models, or feature screens.

## Validate

```powershell
flutter analyze
flutter test
```

Native Windows build remains deferred until the Visual Studio C++ desktop toolchain is installed:

```powershell
flutter build windows
```
