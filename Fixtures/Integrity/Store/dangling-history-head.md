# store: a history head references an unknown point

- Summary: The history head is 77, which is not one of the history points.
- Consumer: machine
- Run: poietic info -d dangling-history-head.poietic --json
- Exit Code: 1
- Expectation: The command rejects the store and the structured error identifies the unknown history head 77.
