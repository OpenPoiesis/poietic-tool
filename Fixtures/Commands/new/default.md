# new: default creates an empty main composite

- Summary: Create a design with no behaviour-changing options.
- Consumer: machine
- Run: poietic new --json
- Exit Code: 0
- Expectation: The result is successful, issues is empty, and the only artifact is a `design` artifact in `poietic` format. The created design has one empty composite, and root `main` refers to that composite.
