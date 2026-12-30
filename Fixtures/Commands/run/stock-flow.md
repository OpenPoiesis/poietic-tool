# run: inline simulation result shape

- Summary: Run a small stock-and-flow model and return the simulation document inline.
- Consumer: machine
- Run: poietic run -d stock-flow.poietic --json --inline-result --start-time 0 --final-time 2 --time-step 1
- Exit Code: 0
- Expectation: The result is successful and issues is empty; the content kind is `simulation`. Time settings are start_time 0, time_step 1 and final_time 2. The document has four double-valued columns in order `time`, `account`, `rate` and `interest`, each with three values. Numerical values are not part of this expectation.
