# raw design: a missing object ID is not silently accepted

- Summary: An object has no `object_id` and is imported with `--identity require`.
- Consumer: machine
- Run: poietic import --identity require -d target.poietic missing-object-id.poietic --json
- Exit Code: TBD
- Expectation: Under `--identity require`, the importer does not silently generate an identity. It reports the missing object ID; whether that is a rejection or a warning is still open.
- Known issue: [#11](https://github.com/OpenPoiesis/poietic-tool/issues/11) — currently the import exits successfully, generates an ID, and reports no issue.
