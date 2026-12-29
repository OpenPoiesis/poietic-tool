# store: malformed JSON is rejected

- Summary: A truncated store document is not valid JSON.
- Consumer: human
- Run: poietic info -d malformed-json.poietic
- Exit Code: 1
- Expectation: The human error identifies malformed JSON, and does not use the same message as an empty file.
