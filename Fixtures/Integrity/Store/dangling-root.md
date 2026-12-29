# store: a root references an unknown composite

- Summary: Root `main` refers to composite 99, which is not present.
- Consumer: machine
- Run: poietic info -d dangling-root.poietic --json
- Exit Code: 1
- Expectation: The command rejects the store and the structured error identifies the unknown composite 99 for root `main`.
