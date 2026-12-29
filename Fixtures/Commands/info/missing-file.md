# info: a missing design file is rejected

- Summary: The design path does not name an existing file.
- Consumer: machine
- Run: poietic info -d missing.poietic --json
- Exit Code: 1
- Expectation: The structured error reports that the design store cannot be opened at the missing path.
