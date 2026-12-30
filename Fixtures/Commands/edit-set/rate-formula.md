# edit set: change a formula

- Summary: Set the formula of an existing auxiliary.
- Consumer: machine
- Run: poietic edit set -d rate-formula.poietic rate formula=0.05 --json
- Exit Code: 0
- Expectation: The result is successful and issues is empty. The changes report one changed object and no added or removed objects, and a new composite version is created.
