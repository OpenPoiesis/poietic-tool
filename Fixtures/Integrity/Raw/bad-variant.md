# raw design: an invalid variant type is rejected

- Summary: An attribute uses variant type `lightyear`.
- Consumer: human
- Run: poietic import -d target.poietic bad-variant.poietic
- Exit Code: 1
- Expectation: The import is rejected with an error that identifies the invalid variant in user terms and does not expose a raw Swift decoding value.
