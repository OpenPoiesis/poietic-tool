# Structured Output

Some commands support structured output that is enabled by passing `--json` option. Structured
output is printed as one JSON document to standard output.

The current schema version is 1.

The result is an envelope:

```json
{
  "schema_version": 1,
  "status": "ok",
  "content": {
    "kind": "edit_result",
    "data": {}
  },
  "issues": []
}
```

`status` is `ok` or `error`; the process exit status follows it. A command
failure carries an `error` object:

```json
{
  "schema_version": 1,
  "status": "error",
  "issues": [],
  "error": {
    "code": "metamodel_issues",
    "message": "Design does not conform to the metamodel",
    "hints": ["Review the design issues and correct the design."]
  }
}
```


## Result Content

The `content.kind` identifies the payload shape. The main payload fields are:

| Command | Kind | Data |
|---|---|---|
| `new` | `edit_result` | `message`, `location` |
| `info` | `design_info` | Metric key/value map |
| `inspect` | `object` | Object detail: `object_id`, `version_id`, `type`, `topology`, stored `attributes` |
| `validate` | `validation` | `valid` |
| `import` | `edit_result` | `composite_version_id` |
| `set-root` | `selection` | `name`, optional `composite_id`, `changed` |
| `metamodel` | `metamodel` | Encoded metamodel (`name`, `version`, `traits`, `types`, `constraints`, `edge_rules`) |
| `metamodel <object-type>` | `object_type` | Encoded object type |
| `features` | `features` | `operators`, `functions`, `variables` |
| `run` | `simulation` | file output: `path`, `format`; inline: `time_settings`, typed `columns` |
| `write-dot` | `diagram` | `path`, `format` (`dot`) |
| `export-svg` | `diagram` | `path`, `format` (`svg`) |

Edit subcommands:

| Command | Kind | Data |
|---|---|---|
| `edit add` | `edit_result` | `object_id`, `composite_version_id` |
| `edit set`, `edit unset` | `edit_result` | `object_id`, `composite_version_id`, `attributes` |
| `edit connect` | `edit_result` | `edge_id`, `composite_version_id` |
| `edit remove` | `edit_result` | `object_id`, `cascaded_object_ids`, `composite_version_id` |
| `edit auto-parameters` | `edit_result` | `added`, `removed`, `missing_unnamed`, optional `composite_version_id` |
| `edit undo`, `edit redo` | `history` | `action`, optional `history_head_id`, optional `main_composite_version_id` |
| `edit prune-history` | `history` | `composite_id`, `kept`, `removed` |
| `edit layout`, `edit align` | `edit_result` | `count`, optional `composite_version_id` |
| `edit create-composite` | `edit_result` | `composite_id`, `version_id` |
| `edit remove-composite` | `edit_result` | `count` |

List subcommands:

| Command | Kind | Data |
|---|---|---|
| `list composites` | `design_info` | `composites` |
| `list versions` | `design_info` | `versions` |
| `list history` | `history` | `undo`, `redo` |
| `list roots` | `selection` | `roots` entries with `name`, `composite_id` |
| `list objects` | `objects` | `unstructured`, `nodes`, `edges`; edge entries carry `object`, `origin`, `target` |
| `list names` | `object_names` | `names` |
| `list formulas` | `formulas` | `formulas` entries with `object`, `formula` |
| `list graphical-functions` | `graphical_functions` | `functions` entries with `object`, optional `points` |
| `list pseudo-equations` | `pseudo_equations` | `equations` entries with `stock`, `inflows`, `outflows` |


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

`--verbose` affects the human text output only; it does not change the
structured result.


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

When `run --json --output <file>` is used, the result content instead identifies
the written simulation file:

```json
{
  "content": {
    "kind": "simulation",
    "data": {
      "path": "result.csv",
      "format": "csv"
    }
  }
}
```

File results from `run`, `write-dot`, and `export-svg` identify the written file
with `path` and `format`.
