# raw design: an invalid topology is rejected

- Summary: An object declares topology `invalid`.
- Consumer: machine
- Run: poietic import -d target.poietic invalid-topology.poietic --json
- Exit Code: 1
- Expectation: The import is rejected and the structured error identifies the invalid topology value `invalid`.
