
# CHANGELOG

> This is in reverse chronological order – newest at the top.

## Poietic v0.13.0

Improvements to the machine and human output.

**Breaking Changes:**

Machine/Structured command results (`--json`):

- new optional top-level `changes` – contains design changes from editing commands:
  `edit add`, `edit set`, `edit unset`,
  `edit connect`, `edit remove`, `edit layout`, `edit align`, and `import`.
- new optional top-level `artifacts` with entries `identifier`, `format`, and `url` – list of
  files produced commands. Used by `new`, `write-dot`, `export-svg` and `run`.
- `content` is now optional.
- Simulation data can be embedded in the JSON result with `run --json --inline-result`.
- Structured content kinds and fields changed – refer to the documentation for full details.
  
## Poietic v0.12.0

Main topic: introduced concept of Composites and added unified structured output.

**Breaking Changes:**

- `export` command was renamed to `extract`
- `write-dot` and `export-svg` no longer create default output files. Use `--output <file>` to write
  a file or redirect standard output.
- `builtins` command was renamed to `features`; it now supports structured `--json` output with
  operators, functions and variables.
- `show` is renamed to `inspect`; `--debug` is replaced by the shared `--verbose`.
- `list` is now a command group instead of defaulting to all objects. Use `list objects` for the
  previous all-objects view; the old positional list type and the `all` alias are gone.
  Design-level subcommands no longer accept `--composite` or `--type`.
- `new` now creates an empty main composite by default. The `--create-main` option was replaced by
  `--create-empty`/`--no-create-empty` and `--set-main`/`--no-set-main`; use `--no-create-empty`
  to create a design without composites.
- `edit create-composite` no longer automatically sets the new composite as main. Use the new
  `--set-main` option or `set-root main` to assign it; otherwise it remains unrooted.
- Former planes are roughly equivalent to new concept of composite versions
- composite selection now uses `--composite <composite-or-version-id>` instead of `--plane`.
  A composite ID selects its current version from history. Named composites are no longer supported.

**Other Changes:**

- Added structured command output with `--json` for `new`, `info`, `inspect`, `validate`, `import`,
  `set-root`, all `edit` subcommands, and all `list` subcommands. Results use a versioned envelope.
- Added `--verbose` option that adds detail to human-readable output.
- `extract` command ignores duplicate object references in a selection.
- `import` command now defaults to `--identity auto`, preserving available object IDs and creating
  new IDs for conflicts.
- `run` command:
    - now supports structured `--json` output
    - In file mode the result carries `path` and `format`; `--inline-result` embeds the simulation
      data.
    - With `--json`, a file path is required unless `--inline-result` is used, and content output
      to standard output is rejected.
    - Output files are included in the structured result as `path` together with `format`.
    - Added a column-oriented `json` simulation content format as `columns` with type
      specification (`double` or `variant`)
    - Structured result includes `time_settings`
- `write-dot` and `export-svg` commands:
    - now write to standard output by default
    - support structured `--json` output
    - With `--json`, `--output <file>` is required and the result carries `path` and `format` with
      content kind `diagram`.
    - Output files are included in the structured result as `path` together with `format`.
- `metamodel` command:
    - now supports structured `--json` output using an explicit encoded representation of the core
      metamodel.
- Added `list roots` for named root mappings. `list graphical-functions` now honors `--type`;
  `list pseudo-equations` reports simulation planning failures.
- `validate` now exits with a non-zero status when the design is invalid.
- The short `-v` alias for `--verbose` was removed from `edit auto-parameters`;
  use the shared `--verbose`.
- `new --import` imports into a composite and sets it as main by default; use `--no-set-main`
  to leave the imported composite unrooted.
- New top-level `set-root` command: `set-root NAME COMPOSITE_ID` sets a named root
  and `set-root --unset NAME` unsets it.
- `info` now lists roots and works for designs without a main composite.
- `edit undo` and `edit redo` can target a composite version with `--composite-version` or a history
  point with `--history-point`, and report the reached history point and main composite version.
- (FIX) `info` reports history point count for the active undo/current/redo chain only.
- (FIX) Undo to an older history point no longer breaks the order of subsequent redo operations.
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
