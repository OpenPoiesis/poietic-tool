
# CHANGELOG

> This is in reverse chronological order – newest at the top.

## Poietic v0.12 (WIP)

- **Breaking change:** the `show` command was renamed to `inspect`; its `--debug` option was renamed to `--verbose`.
- New `--json` flag for structured, machine-readable command output. Currently supported by: `new`, `info`, `inspect` and `edit add`; other commands will follow.
- **Behavior change:** `--no-append-history` commits the resulting composite version without changing the current composite selection. Such a version is not part of the undo/redo history and must be referenced explicitly with `--composite <composite-version-id>`.
- **Breaking change:** `new` now creates an empty main composite by default. The `--create-main` option was replaced by `--create-empty`/`--no-create-empty` and `--set-main`/`--no-set-main`; use `--no-create-empty` to create a design without composites.
- `new --import` imports into a composite and sets it as main by default; use `--no-set-main` to leave the imported composite unrooted.
- **Breaking change:** `edit create-composite` no longer automatically sets the new composite as main. Use the new `--set-main` option or `set-root main` to assign it; otherwise it remains unrooted.
- New top-level `set-root` command: `set-root NAME COMPOSITE_ID` sets a named root and `set-root --unset NAME` unsets it.
- `info` now lists roots and works for designs without a main composite.
- introduced concept of Composites
- **Breaking change:** composite selection now uses `--composite <composite-or-version-id>` instead of `--plane`. A composite ID selects its current version from history. Named composites are no longer supported.
- **Breaking change:** `list` uses `composites` and `versions` instead of `named-planes` and `planes`; `list history` lists history point IDs.
- `edit undo` and `edit redo` can target a composite version with `--composite-version` or a history point with `--history-point`, and report the reached history point and main composite version.
- (FIX) `edit prune-history` keeps composite versions that are not referenced by the history, such as versions committed with `--no-append-history`.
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
