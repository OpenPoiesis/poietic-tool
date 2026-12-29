# store: an unknown metamodel is rejected

- Summary: The store declares metamodel `NoSuchMetamodel`.
- Consumer: machine
- Run: poietic info -d unknown-metamodel.poietic --json
- Exit Code: 1
- Expectation: The command rejects the store and the structured error identifies the unknown metamodel `NoSuchMetamodel`.
