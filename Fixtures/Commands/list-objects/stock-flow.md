# list objects: groups and references

- Summary: List a stock, an auxiliary and a flow rate connected by three edges.
- Consumer: machine
- Run: poietic list objects -d stock-flow.poietic --json
- Exit Code: 0
- Expectation: The content kind is `objects_by_topology`. It contains three nodes (`account` Stock, `rate` Auxiliary, `interest` FlowRate) and three edges in ID order: Parameter from rate to interest, Parameter from account to interest, and Flow from interest to account. Unstructured is empty; issues is empty.
