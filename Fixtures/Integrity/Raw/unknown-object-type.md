# raw design: an unknown object type is rejected

- Summary: An object declares type `WarpDrive`.
- Consumer: machine
- Run: poietic import -d target.poietic unknown-object-type.poietic --json
- Exit Code: 1
- Expectation: The import is rejected and the structured error identifies the unknown object type `WarpDrive`.
