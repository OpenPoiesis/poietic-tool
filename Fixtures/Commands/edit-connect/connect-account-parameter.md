# edit connect: add a parameter edge

- Summary: Add the missing Parameter edge from the account stock to the interest flow rate.
- Consumer: machine
- Run: poietic edit connect -d connect-account-parameter.poietic Parameter account interest --json
- Exit Code: 0
- Expectation: The result is successful and issues is empty. The changes report one added object and no changed or removed objects, and a new composite version is created.
