# edit add: add an auxiliary to an empty design

- Summary: Add one Auxiliary to an empty main composite; the command creates a new composite version.
- Consumer: machine
- Run: poietic edit add -d add-to-empty.poietic Auxiliary name=rate formula=1 --json
- Exit Code: 0
- Expectation: The new node is added to the main composite. The machine result reports one added object and a new version.
