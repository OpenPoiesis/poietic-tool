# store: an empty file is rejected

- Summary: A zero-byte file is not a design store.
- Consumer: human
- Run: poietic info -d empty.poietic
- Exit Code: 1
- Expectation: The human error identifies an empty store rather than generic corrupted data.
