# info: a directory is not accepted as a design

- Summary: The design path is the case directory itself.
- Consumer: machine
- Run: poietic info -d . --json
- Exit Code: 1
- Expectation: The command rejects the path as not being a design store and reports the path it tried to open.
