# Structured Output

Some commands support structured output that is enabled by passing `--json` option. Structured
output is printed as one JSON document to standard output.

The current schema version is 1.

## Envelope

The result is an envelope. A command that changes the design but has no content of its
own looks like this:

```json
{
  "schema_version": 1,
  "status": "ok",
  "changes": {
    "composite_versions": [
      {
        "composite": "170",
        "original_version": "168",
        "version": "263",
        "added_objects": ["265"],
        "changed_objects": [],
        "removed_objects": []
      }
    ],
    "unchanged_composites": [],
    "history_head": "266",
    "main_version": "263"
  },
  "issues": []
}
```

A command may also carry command-specific content:

```json
{
  "schema_version": 1,
  "status": "ok",
  "content": {
    "kind": "parameter_diagnostics",
    "data": {
      "missing_unnamed": ["6"]
    }
  },
  "changes": {
    "composite_versions": [],
    "unchanged_composites": ["2"]
  },
  "issues": []
}
```

A command that writes files may instead carry top-level artefacts:

```json
{
  "schema_version": 1,
  "status": "ok",
  "artefacts": [
    {
      "identifier": "diagram",
      "format": "dot",
      "url": "file:///tmp/diagram.dot"
    }
  ],
  "issues": []
}
```

`status` is `ok` or `error`; the process exit status follows it. A command failure
carries an `error` object:

```json
{
  "schema_version": 1,
  "status": "error",
  "issues": [],
  "error": {
    "code": "tool_error",
    "message": "Unknown object 'nosuch'",
    "hints": []
  }
}
```

Rules:

- `content` is optional. Commands whose outcome is fully described by design changes
  omit it.
- `changes` is optional. It is present when the command reports design changes.
- `artefacts` is optional. It lists files or other data products written by the command.
- `issues` is always present and may be empty. It holds user-facing design issues.
- `error` is present for a failed command. `content` and `error` are mutually exclusive.
- Absent optional members are omitted from JSON, never set to `null`.
- IDs are strings.
- `--verbose` affects human output only and does not change the structured result.

## Changes

`changes` reports changes to the design. The current shape is:

```json
{
  "composite_versions": [
    {
      "composite": "170",
      "original_version": "168",
      "version": "263",
      "added_objects": ["265"],
      "changed_objects": [],
      "removed_objects": []
    }
  ],
  "unchanged_composites": [],
  "history_head": "266",
  "main_version": "263"
}
```

Each `composite_versions` element is the net difference between the original and the new
version of one composite:

- `composite` is the composite ID.
- `original_version` is optional; it is absent for a newly created composite.
- `version` is the composite version created by the command.
- `added_objects`, `changed_objects` and `removed_objects` are object IDs.

The object lists are a content difference, not an operation log. An object created and then
removed in the same command does not appear; an object changed back to its original content
does not appear. An object that is modified and then removed appears only in
`removed_objects`.

`unchanged_composites` contains the composite IDs explicitly targeted by the command where
no new version was created. It is not a list of all unchanged composites in the design.

`history_head` and `main_version` describe the resulting design state when the command
created a new version. They are omitted for results with no new version.

The following commands currently report changes and have no content:

`edit add`, `edit set`, `edit unset`, `edit connect`, `edit remove`, `edit layout`,
`edit align`, and `import`.

`edit auto-parameters` reports changes and has content (see below).

The history and root commands (`edit undo`, `edit redo`, `edit prune-history`, and `set-root`)
and the composite-level commands (`edit create-composite` and `edit remove-composite`) still
report their outcomes in `content`; they do not yet populate `changes`.

## Artefacts

`artefacts` lists files or other data products produced by the command. Each entry is:

```json
{
  "identifier": "diagram",
  "format": "dot",
  "url": "file:///tmp/diagram.dot"
}
```

- `identifier` names the artefact within the command result.
- `format` identifies the file format, such as `dot`, `svg`, `csv`, `json`, or `gnuplot`.
- `url` is a file URL pointing to the artefact.

The current file-producing commands are:

| Command | Artefacts |
|---|---|
| `new` | `design` / `poietic` |
| `write-dot` | `diagram` / `dot` |
| `export-svg` | `diagram` / `svg` |
| `run` (CSV) | `simulation` / `csv` |
| `run -f json` | `simulation` / `json` |
| `run -f gnuplot` | `data` / `csv`, plus `chart_<name>` / `gnuplot` for each chart |

With `--json`, file-producing commands require a file destination. `write-dot` and
`export-svg` reject `--output -`; `run` has its own `--inline-result` mode for simulation
data. Human output keeps the direct stdout workflow when no output path is given; when a
file is written, the command prints the generated paths.

## Result Content

The `content.kind` identifies the payload shape.

| Command | Kind | Data |
|---|---|---|
| `set-root` | `root_change` | `name`, optional `composite_id`, `changed` |
| `info` | `design_info` | Metric key/value map |
| `list composites`, `list versions` | `persistent_id_list` | `ids` |
| `list history` | `history` | optional `head`, `undo`, `redo` |
| `list roots` | `roots` | `roots` entries with `name`, `composite_id` |
| `list objects` | `objects_by_topology` | `unstructured`, `nodes`, `edges`; edge entries carry `object`, `origin`, `target` |
| `list names` | `object_names` | `names` |
| `list formulas` | `formulas` | `formulas` entries with `object`, `formula` |
| `list graphical-functions` | `graphical_functions` | `functions` entries with `object`, optional `points` |
| `list pseudo-equations` | `pseudo_equations` | `equations` entries with `stock`, `inflows`, `outflows` |
| `inspect` | `object` | `object_id`, `version_id`, `type`, `topology`, stored `attributes` |
| `validate` | `validation` | `valid` |
| `metamodel` | `metamodel` | Encoded metamodel (`name`, `version`, traits, types, constraints, edge rules) |
| `metamodel <object-type>` | `object_type` | Encoded object type |
| `features` | `features` | `operators`, `functions`, `variables` |
| `run --json --inline-result` | `simulation` | `time_settings`, typed `columns` |
| `edit auto-parameters` | `parameter_diagnostics` | `missing_unnamed` object IDs |
| `edit undo`, `edit redo` | `history` | `action`, optional `history_head_id`, optional `main_composite_version_id` |
| `edit prune-history` | `history` | `composite_id`, `kept`, `removed` |
| `edit create-composite` | `edit_result` | `composite_id`, `version_id` |
| `edit remove-composite` | `edit_result` | `count` |

The following edit commands currently have no content; their changes are in `changes`:
`edit add`, `edit set`, `edit unset`, `edit connect`, `edit remove`, `edit layout`,
`edit align`, and `import`.

### Object detail

`inspect --json` returns content kind `object`:

```json
{
  "kind": "object",
  "data": {
    "object_id": "4",
    "version_id": "18",
    "type": "Note",
    "topology": { "type": "node" },
    "attributes": [
      {
        "name": "note",
        "value": { "type": "string", "value": "" }
      }
    ]
  }
}
```

`attributes` contains only stored attribute values. An attribute that is not
stored is omitted; the metamodel supplies the declared attribute set, their
types and defaults. Attributes not declared by the object type appear in the
same list. Attributes are listed in a stable order: declared attributes in
metamodel order, then undeclared attributes by name.

`topology` is a single object. Its `type` is `node`, `edge` or `unstructured`;
an edge also carries string `origin` and `target` object IDs.

Each attribute `value` uses the design-content variant encoding, not a plain
JSON value: an object with `type` and `value` members. The variant type names
are `bool`, `int`, `float`, `string`, `point`, `bool_array`, `int_array`,
`float_array`, `string_array` and `point_array`. Points are `[x, y]`. The
`type` member is authoritative because JSON numbers alone do not distinguish
integers from floating-point values. The same encoding is used by design
content (`format_version` 0.3.0).

### Simulation content

`run -f json` and the inline data of `run --json --inline-result` use the same
column-oriented simulation document:

```json
{
  "time_settings": {
    "start_time": 0,
    "time_step": 1,
    "final_time": 10
  },
  "columns": [
    {
      "name": "time",
      "type": "double",
      "values": [0, 1, 2]
    },
    {
      "name": "account",
      "type": "double",
      "values": [100, 102, 104.04]
    }
  ]
}
```

Each column carries its `name`, its `type`, and its `values`. The type is
`double` or `variant`. Variant columns use the standard encoded variant values.

With `--json --output <file>`, the simulation is written to the file and reported
in `artefacts`; it is not embedded in `content`. Use `--inline-result` to include
the simulation document in `content`.
