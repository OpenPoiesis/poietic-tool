# inspect: missing object

- Summary: Request an object name that is not in the design.
- Consumer: both
- Run: poietic inspect -d one-auxiliary.poietic nosuch
- Exit Code: 1
- Expectation: Both forms reject the unknown name; the machine result has status error and reports Unknown object 'nosuch'
