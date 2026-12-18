
# CHANGELOG

> This is in reverse chronological order – newest at the top.

## Poietic (next)

- introduced concept of Composites
- **Breaking change:** composite selection now uses `--composite <composite-or-version-id>` instead of `--plane`. A composite ID selects its current version from history. Named composites are no longer supported.
- **Breaking change:** `list` uses `composites` and `versions` instead of `named-planes` and `planes`; `list history` lists history point IDs.
- `edit undo` and `edit redo` can target a composite version with `--composite-version` or a history point with `--history-point`, and report the reached history point and main composite version.
- (FIX) `info` reports history point count for the active undo/current/redo chain only.
- (FIX) Undo to an older history point no longer breaks the order of subsequent redo operations. (from PoieticCore)
- Removed the `create-library` command.

## Poietic v0.11

- **Breaking change:** `set` command has now `set-multiple` usage, and `set-multiple` is removed.
Use: `poietic edit set rabbits formula=100 color=white`
- `metamodel` command prints whether the attribute is optional and prints default value.
- New `ln(x)` built-in function (from PoieticCore)
- Formalised support of CJK characters in variable names (from PoieticCore)
- (FIX) Corrected error reporting on invalid number literals in formulas (from PoieticCore).
- (FIX) `info` command prints absolute design path.
- (FIX) `run` command prints display name only for object variables, not internals.
- (FIX) `write-dot` command redirects to stdout when path is `'-'`.
- (FIX) `auto-parameters` fixed regression where nodes were parameter nodes were deleted instead of edges. (from PoieticFlows)
