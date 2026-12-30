# new: --no-set-main leaves the empty composite unrooted

- Summary: Create an empty composite without setting the main root.
- Consumer: machine
- Run: poietic new --json --no-set-main
- Exit Code: 0
- Expectation: The result is successful, issues is empty, and the only artifact is a `design` artifact in `poietic` format. The created design has one empty composite and no `main` root.
