# raw design: duplicate object IDs are rejected

- Summary: Two object entries claim the same object ID.
- Consumer: machine
- Run: poietic import -d target.poietic duplicate-id.poietic --json
- Exit Code: 1
- Expectation: The import is rejected and the structured error identifies the duplicate object identity `6`.
