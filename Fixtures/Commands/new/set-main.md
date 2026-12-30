# new: explicit --set-main creates an empty main composite

- Summary: Request main explicitly while creating an empty design.
- Consumer: machine
- Run: poietic new --json --set-main
- Exit Code: 0
- Expectation: The result is successful, issues is empty, and the only artifact is a `design` artifact in `poietic` format. The created design matches the default form: one empty composite, with root `main` referring to it.
