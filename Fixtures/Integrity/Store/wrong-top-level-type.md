# store: a non-object top-level document is rejected

- Summary: The file contains a top-level JSON array rather than a store object.
- Consumer: machine
- Run: poietic info -d wrong-top-level-type.poietic --json
- Exit Code: 1
- Expectation: The structured error identifies that the top-level design document must be a JSON object.
