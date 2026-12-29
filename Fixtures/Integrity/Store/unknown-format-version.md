# store: unknown format version is rejected

- Summary: A store whose only deliberate defect is `format_version` 0.9.9 must be rejected as an unsupported format, not read through a fallback reader.
- Consumer: machine
- Run: poietic info -d unknown-format-version.poietic --json
- Exit Code: 1
- Expectation: The structured failure identifies format version 0.9.9 as unsupported. It must not report an unrelated missing property from an older reader.
