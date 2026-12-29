# inspect: one auxiliary

- Summary: Inspect an auxiliary with a stored name and formula.
- Consumer: both
- Run: poietic inspect -d one-auxiliary.poietic rate
- Exit Code: 0
- Expectation: Both forms describe an Auxiliary named `rate`. The machine result has content kind `object` and includes the stored attributes `name`, `formula`, `position` and `z_index`.
