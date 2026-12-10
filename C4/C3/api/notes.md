# C3 — Central Server API Components: notes

## Reference check
C4 documentation (c4model.com/diagrams/component): a component view zooms into ONE container; primary elements are its components,
supporting elements are the other containers of the system (and people/systems) that connect directly to them. Applied as such:
8 components inside the dashed Central Server API boundary; Mobile Application, Administration Dashboard and Central Application
Database outside it. Image-level reference research was not performed beyond this page; shapes follow the skill's official C4 set.

## Shapes
Components = box · Mobile Application = mobile-device (C4 "Mobile App") · Administration Dashboard = desktop-window (Flutter Desktop; an extension shape, not in the official C4 set, labelled as such in the legend)
· Central Application Database = cylinder. Orange = external container, blue = component (C4 example colours).

## Uniform size
All 11 elements are 288 x 180 px (ratio 1.6, the minimum aspect of the mobile-device shape). Names/descriptions wrap in full; nothing is truncated.

## Composition
Zigzag of the 7 sibling components (Food, Medical, Library, Profile, Planning, Adherence, Identity) in two interleaved rows; the REST API Interface
sits above, the database below. Each row's gaps carry the vertical lines of the other row, so API->component and component->DB lines run straight.

## Crossings (2, deliberate and unavoidable)
The API Interface and the database both connect to the same 7 components, and Library has 4 domain links, so the graph is non-planar
(brute-force minimum over all component orders = 2). They are r05 x r13 (API->Medical crosses Food->Library) and
r04 x r14 (API->Profile crosses Library->Planning); both are clean perpendicular crossings at row gaps.

## Verification
Structural: 11 elements, 22 relationships, all present, 0 errors. Geometry: 0 node/label/boundary/port issues; only the 2 crossings above.
Rendered PNG inspected in full and in close-up crops. Layout uses explicit routes (all ends on the 16-anchor grid, perpendicular stubs).
Assumption: the parent software-system name "Nutrition Platform" is a placeholder (not in the source; not drawn in C3).
