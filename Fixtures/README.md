# Fixtures

Small, inspectable cases for the `poietic` command-line tool.

They are currently run by hand. The expectations are recorded for review but
are not checked by the runner.

## Scope

These cases cover the shape and content of CLI output. A `run` case may check
stdout, stderr, exit status, written artifacts, and basic artifact shape such
as column names, column count and row count.

Out of scope:

- Simulation correctness.
- Numerical and analytical results.
- Simulation plan and simulation result related values.

## Rules

- The fixture tree is **read-only during runs**. The runner copies the whole
  tree to `../out/Fixtures` and never changes the source.
- Each execution starts from a fresh copy. This includes the human and machine
  forms of one case: a mutating command must not let the second form see the
  result of the first.
- A case is one Markdown note. The note's directory is its case set.
- Inputs are shared only within their folder. There is no global pool of
  shared designs and no per-folder index.
- Inputs may be shared by several cases in the same folder.

Naming:

- A case with exactly one input should use the same stem as its note. 
  For example: `one-auxiliary.poietic` and `one-auxiliary.md`.
- Cases with several inputs, or none, name their inputs in the note.

## Layout

- `Commands/<command>/` contains the cases for one leaf command. The command is
  named by its complete CLI path joined with hyphens: `inspect`, `edit-add`,
  `list-formulas`. Command groups such as `edit` and `list` are not directories.
  Two commands must not flatten to the same name.
- `Integrity/Store/` contains damaged store files, exercised through
  store-reading commands such as `info`.
- `Integrity/Raw/` contains damaged interchange documents, exercised through
  `import` or `new --import`.

- **Valid inputs** are made with the current tool.
- Deliberately **damaged inputs** are made by hand from a small known-good document.
  Damaged inputs should introduce one defect.
- A case whose subject is how a tool command handles a bad input belongs beside that
  command.
- A case whose subject is the library handling of damaged content belongs under `Integrity`.

## Case notes

The note is the case. It records:

```text
Summary       what the case exercises
Consumer      human, machine or both
Run           the command to execute
Exit Code     expected process exit status
Expectation   what should be true
Known issue   optional, for a current divergence
```

`Run` is the command line for a single-consumer case. A `machine` case already
has `--json` in its `Run`. For `Consumer: both`, `Run` is the human form; the
machine form is the same command with `--json` added. Use `both` only when that
transformation is valid. For file-producing commands and other cases where the
machine invocation differs, use separate single-consumer cases rather than
implying an equivalence.

`Exit Code` may be `TBD` while the desired policy is undecided. Such a case is
a reproducer, not yet a checkable case.

`Expectation` is a short claim about the intended result, not a copy of the
captured output. Exact expectations, when introduced, will be adjacent files
identified by case and consumer, with stdout and stderr kept separate. Do not
record the current result of a known bug as the expected result.

## Running

From the `poietic-tool` directory:

```sh
Fixtures/run Commands/inspect/one-auxiliary.md
Fixtures/run Commands/edit-add/add-to-empty.md
Fixtures/run Integrity/Store/unknown-format-version.md
```

The runner resolves `poietic` through `PATH`. To use the checkout build
instead of an installed binary:

```sh
PATH="$PWD/.build/out/Products/Debug:$PATH" Fixtures/run Commands/inspect/one-auxiliary.md
```

The runner executes the note's `Run` line exactly. It does not add `--json`,
evaluate `Consumer`, or check `Exit Code` or `Expectation`. The copied tree at
`out/Fixtures` is disposable and may be inspected after a run.
