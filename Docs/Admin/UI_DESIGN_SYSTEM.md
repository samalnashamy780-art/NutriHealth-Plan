# Admin UI Design System

Status: active implementation reference for `frontend/admin/`.

This guide is the shared reference for theme, responsive layout, and reusable
components. Keep [admin_tokens.dart](../../frontend/admin/lib/config/theme/admin_tokens.dart)
and [admin_theme.dart](../../frontend/admin/lib/config/theme/admin_theme.dart)
as the code source of truth; do not introduce a second palette or duplicate
theme implementation.

## Visual foundations

- Framework: Flutter Material 3.
- Supported appearances: light and dark, selected through `AdminApp`.
- Brand: nutrition-oriented green, not the crimson brand color in the supplied
  reference archive.
- Primary: `#2F6B4F` in light mode and `#8DC9AA` in dark mode.
- Accent: `#9A5E36` in light mode and `#E7B18D` in dark mode.
- Light background/surface: `#F6F8FA` / `#FFFFFF`.
- Dark background/surface: `#101820` / `#17202A`.
- Status is communicated with text and an icon, not color alone.
- No font asset was supplied for this project; retain platform font fallback.

Use semantic values from `AdminTokens` and `Theme.of(context).colorScheme`.
Feature widgets must not introduce their own raw brand colors.

## Layout tokens

| Purpose | Values |
|---|---|
| Spacing | 4, 8, 12, 16, 24, 32, 48 logical pixels |
| Radius | 4 input, 8 card, 12 panel, 16 dialog, 999 pill |
| Compact breakpoint | 600 logical pixels |
| Header/tablet breakpoint | 900 logical pixels |
| Desktop breakpoint | 1200 logical pixels |

Use `AdminTokens.isCompact`, `isTablet`, and `isDesktop` when the named helper
matches the layout decision. For local constraints, use `LayoutBuilder` rather
than assuming the full window width.

## Shared component map

Implementation lives in
[design_system.dart](../../frontend/admin/lib/shared/widgets/admin/design_system.dart):

- `AdminPrimaryButton` and `AdminSecondaryButton`: consistent action hierarchy.
- `AdminSurfaceCard`: themed surface for grouped information and empty/error
  states.
- `AdminStatusBadge`: semantic tone plus icon and label.
- `AdminSectionHeader` and `AdminPageHeader`: page structure and responsive
  action placement.
- `AdminDialog`: constrained, scrollable dialog shell.
- `AdminPageTable`: page-level table container; it does not itself transform
  rows for narrow screens.

The central theme is in `frontend/admin/lib/config/theme/`. Prefer the shared
components above before adding feature-specific visual primitives.

## Implemented routes

The route source is
[admin_router.dart](../../frontend/admin/lib/app/admin/admin_router.dart).

| Screen | Route | Notes |
|---|---|---|
| Administration shell | `/` | Navigation shell and foundation landing page. |
| Sign-in | `/login` | Requires the Laravel API for authentication. |
| Measurement units | `/measurement-units` | List; create via `/measurement-units/new`; CSV import via `/measurement-units/import`. |
| Food groups | `/food-groups` | List and management; create via `/food-groups/new`. |
| Dishes | `/dishes` | List and management; create via `/dishes/new`. |
| Food items | `/food-items` | List and management; create via `/food-items/new`. |
| Data sources | `/data-sources` | Search/filter and audited metadata editing; create via `/data-sources/new`. |
| Data releases | `/data-releases` | Search/filter; create draft via `/data-releases/new`; only draft metadata can be edited. |
| Food portions | In the food-item editor | Open a draft food item and scroll to its portions section. |

Edit routes (`/measurement-units/edit`, `/food-groups/edit`, `/dishes/edit`,
`/food-items/edit`, `/data-sources/edit`, and `/data-releases/edit`) receive the
selected record through router state. Open them from their list rather than
pasting the route into the address bar.

## Data-heavy screens

The supplied reference suggests these behaviors for future list and report
interfaces:

1. Use a table when available width can support the columns; on narrow layouts,
   switch to cards that preserve the same key fields and actions.
2. Keep column labels accessible and make overflow or horizontal scrolling
   explicit.
3. Keep search and filters adjacent. Show loading and clear states.
4. Edit filters as a draft and apply them only after confirmation; Cancel,
   Close, or barrier dismissal must not alter active filters.
5. Derive AppBar accents from `Theme.of(context).colorScheme.primary`; do not
   hard-code decorative colors.

These are design rules, not a claim that a generic responsive table or filter
dialog is already wired into every feature. Add such components only when a
feature needs them, with localized labels and focused widget tests.

## Feature-screen checklist

- Read/write controls follow the server's role and draft-release rules.
- Client validation improves the form but does not replace Laravel validation.
- Loading, empty, error, and success states are visible and use shared spacing
  and surfaces.
- Destructive or governance-sensitive actions require clear confirmation and
  must not bypass audit or release rules.
- English and Arabic text uses the project's localization conventions; layout
  uses directional alignment and works in both text directions.
- New components stay in Presentation; API mapping stays in Data; domain types
  remain independent of Flutter widgets.

## Reference provenance and adaptation

The user-supplied archive references Certificate Studio's theme/shared-widget
patterns, a responsive report table, and Qayd's AppBar. Repository names,
commits, and source paths are recorded in
[SOURCES.txt](../../frontend/admin/SOURCES.txt).

The current platform theme and shared widgets were already established before
this archive. Reuse the archive's useful patterns selectively; do not copy its
brand palette, add an unprovided font, or duplicate existing theme/card/dialog
code. Review each source repository's license before importing implementation
code. [UI_DESIGN_SYSTEM_AR.md](./UI_DESIGN_SYSTEM_AR.md) is the Arabic
companion to this guide.
