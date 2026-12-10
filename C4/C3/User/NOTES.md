# C3 diagrams – notes

Files per diagram: `*.svg` (editable vector, primary), `*.png` (preview), `c4_model.json` (canonical model), `layout.json` (positions + routes).
Rebuild: `python3 build_scripts/admin_build.py` / `mobile_build.py` (needs the c4-visual-architecture skill scripts).

## Shape selection
Person -> person; every component -> tabbed component shape; Central Server API -> plain box (server application container, external);
Local Mobile Database -> cylinder (database, external).

## Sizes
All components/containers in both diagrams are exactly 350 x 140 px (hexagon and cylinder included). The person is 270 x 270
(square silhouette, not a container/component).

## Routing
Every connector starts/ends on one of the 16 outline anchors, leaves perpendicular, and has orthogonal routing with explicit
hand-set routes. Bends exist only where a hub (person / Server API Client) fans out to 9 targets, nested so no lines cross.
Both views: 0 geometry issues, structural verification passed.

## Source handling / assumptions
- Two separate models (one per .mmd): the two files describe "Central Server API" and "Server API Client" differently, so they were not merged.
- Mobile: the source lists Account & Session -> Server API Client twice ("Authenticates through" and "Uses authenticated session through");
  drawn as ONE arrow labelled "Authenticates and uses the authenticated session through".
- The enclosing software system ("Platform") and the one-line descriptions of the two scope containers are inferred from the boundary names; they are not drawn
  in C3 except the boundary title. Container technology of the dashboard/mobile app is not stated in the source (model warning).
- Reference-image research (skill Phase B) was not performed in this run.
