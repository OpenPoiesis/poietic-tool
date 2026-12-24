# Advanced Commands and Options

Advanced option summary:

| Option | Overview |
|:----|:----|
| `--composite COMPOSITE` | Base edits on a composite version by ID; a composite ID selects its current version from history |
| `--composite-version ID` | Undo or redo to the nearest history point selecting this composite version |
| `--history-point ID` | Undo or redo to this history point |
| `--no-append-history` | Do not add the resulting edited version to the undo/redo history |
| `--keep ID` | Keep this composite version when pruning the history of its composite |

The options apply to the commands where they are relevant.

Advanced `edit` sub-commands:

| Command | Overview |
|:----|:----|
|`prune-history`| Remove versions of a composite from its history and keep one version |
|`create-composite`| Create a new composite, optionally as main |
|`remove-composite`| Remove a composite with all of its versions |

Advanced top-level commands:

| Command | Overview |
|:----|:----|
|`set-root`| Set or unset a named root composite |

## Composite References

The design consists of composites and composite versions. A composite ID
identifies a composite. A composite version ID identifies one immutable version
of that composite.

Commands that select composite content accept `--composite <reference>`. The
reference can be a composite ID, which selects the current version of that
composite from history, or a composite version ID. When the option is omitted,
the current version of the main composite is used. If the main composite is not
set, an explicit reference is required.

Named composites are no longer supported. Some older designs assigned names to
composites; those names are not used by the current tool.

## Roots

Roots are named references to composites stored with the design, outside the
undo/redo history. The root named `main` is used as the default composite for
commands that accept `--composite`.

Use `set-root NAME COMPOSITE_ID` to set a root and `set-root --unset NAME` to
unset it. 

Setting main does not modify history. If the history head references a version of new main
composite, as it normally does after creating or editing, that version becomes the
current main version. Explicit composite or version reference is required if the new main composite
is not referenced by the history.


See [Set Root Command](Tool.md#set-root-command).

## Undo and Redo Targets

By default, `edit undo` and `edit redo` move one step through the history.

They can also return to a selected point:

- `--composite-version ID` returns to the nearest history point that selects the
  given composite version.
- `--history-point ID` returns directly to the given history point.

The two options are mutually exclusive.

## Derive

When editing, a new composite version is derived from the version selected by
the `--composite` option. It is committed as a new version of the same composite.

## Skipping History

When performing edits, the resulting version can be added to the design without
being added to the undo/redo history. Use the `--no-append-history` option.

The resulting version is committed to the design, but it does **not** become the
current version of its composite: the current version is selected by the
history head, and the history is not altered. To work with a version committed
this way, reference it explicitly with `--composite <composite-version-id>`.

Versions outside the history are preserved by `edit prune-history`, which keeps
the current version and all versions that no history point references.
