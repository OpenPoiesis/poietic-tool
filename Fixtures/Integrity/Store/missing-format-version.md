# store: a required format version is missing

- Summary: The store has no `format_version` property.
- Consumer: machine
- Run: poietic info -d missing-format-version.poietic --json
- Exit Code: 1
- Expectation: The command rejects the file and the structured error identifies the missing required `format_version`.
