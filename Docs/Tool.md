# Command Line Tool

Poietic Flows includes a command-line tool to create, edit and run
Stock and Flow models.

Usage:

```sh
poietic <subcommand> [options]
```

To get help use `--help` either to the top-level tool or to any sub-command:
```sh
poietic --help
poietic edit --help
poietic edit add --help
```

Commands that support structured output can return JSON results; see
[Structured Output](StructuredOutput.md).

Command summary:

| Command | Overview |
|:----|:----|
|`new`| Create an empty design |
|`set-root`| Set or unset a named root composite |
|`info`| Get information about the design |
|`list`| List design entities and composite content |
|`inspect`| Inspect an object |
|`validate`| Validate the design or a composite version |
|`edit`| Edit an object or a selection of objects _(see subcommands below)_ |
|`import`| Import a design into a composite version |
|`extract`| Extract a composite version or a selection of objects as a design document |
|`run`| Run the simulation and generate output |
|`write-dot`| Write a Graphviz DOT file |
|`metamodel`| Describe the metamodel (various output formats) |
|`features`| List built-in functions, operators and variables |
|`export-svg`| Export design as an SVG diagram |

Edit sub-commands:

| Command | Overview |
|:----|:----|
|`set`| Set attribute values of an object |
|`unset`| Remove attribute values from an object |
|`undo`| Undo the last change or return to a selected history point |
|`redo`| Redo the last undone change or return to a selected history point |
|`add`| Create a new node or an unstructured object |
|`connect`| Create a new connection (edge) between two nodes |
|`remove`| Remove an object – a node or a connection |
|`auto-parameters`| Automatically connect parameter nodes: connect required, disconnect unused |
|`layout`| Lay out objects |
|`align`| Align objects on canvas |
|`prune-history`| Remove versions of a composite from the history |
|`create-composite`| Create a new composite |
|`remove-composite`| Remove a composite with all of its versions |


## Commons

Before describing the commands in detail, here are some commonalities of all
the commands.

### Specifying Design File

Most of the commands operate on a design file. Due to iterative usage of the
tool, the design file is not specified on each invocation explicitly.
The default design file name is `design.poietic`. To use another name either
specify an environment variable `POIETIC_DESIGN` or use the `-d` option.
The following three invocations are equivalent:

```bash
# Explicit
poietic new -d MyDesigns/my.poietic
poietic new --design MyDesigns/my.poietic

# Environment variable
export POIETIC_DESIGN=MyDesigns/my.poietic
poietic new
```

### Object References

Multiple commands operating on objects expect an object reference. For example
the `inspect` command or any of the `edit` sub-commands. Object reference can be
given directly either as object ID or as object name.

When an object ID is provided, it must exist in the selected composite version.

When an object name is provided and multiple objects carry the same name, then
one of the objects is selected arbitrarily. It is advised to reference objects
by their names only when it is assured that only one object with given name
exists.

### Composite References

Commands that select composite content accept `--composite <reference>`. The
reference can be a composite ID, which selects the current version of that
composite from history, or a composite version ID. When the option is not
provided, the current version of the main composite is used. If the main
composite is not set, an explicit reference is required.

Composite IDs and composite version IDs are both numeric and are not
interchangeable. Named composites are no longer supported.

### Roots

Roots are named references to composites stored with the design. The root named
`main` identifies the main model composite used when a command does not specify
a composite. Other roots are available for application use.

Roots are an advanced, system-level concern. Use `set-root` to edit them;
use `list roots` or `info` to inspect them.
A root can be set to any existing composite

**Important**: setting `main` does not select a composite version,
so if the target composite does not have a current version in history,
commands will still need an explicit `--composite` reference.

### Metamodel and Object Types

To get the list of object types that the tool supports and to get more
information about the metamodel, run `poietic metamodel`. See the
Metamodel Command documentation for more information.


## New Command

Create a new, empty design.

Usage:

```bash
poietic new [--design <design>] [--import <import> ...] [--force]
            [--create-empty | --no-create-empty] [--set-main | --no-set-main]
```

Options:

- `-i`, `--import <import>`: Import from existing poietic designs. The current
  main composite version of each imported design is used.
- `--force`: Force rewrite the existing design file.
- `--create-empty` / `--no-create-empty`: Create an empty composite when no
  design is imported. Default: `--create-empty`. This option has no effect when
  `--import` is used.
- `--set-main` / `--no-set-main`: Set the newly created or imported composite as
  the main composite. Default: `--set-main`. If no composite is created or
  imported, this option has no effect.

By default the command creates an empty design with one empty main composite.
Use `--no-create-empty` to create a design with no composites. Use
`--no-set-main` to leave the new composite unrooted. The former `--create-main`
option was replaced by `--create-empty` and `--set-main`.

During creation of a new design the user can import one or more designs. Their
current main composite versions are combined into one composite version of the
new design. The imported composite is set as main by default; use
`--no-set-main` to leave it unrooted. No additional empty composite is created
when importing.

Examples:

```bash
poietic new
poietic new --no-create-empty
poietic new --import ../poietic-examples/ThinkingInSystems/Capital.poietic
```

See also: `auto-parameters` subcommand of `edit`.


## Set Root Command

Set or unset a named root composite.

Usage:

```bash
poietic set-root [--design <design>] <name> <composite-id>
poietic set-root [--design <design>] --unset <name>
```

Arguments:

- `<name>`: Name of the root to set or unset.
- `<composite-id>`: Composite ID to which the root is set. Required unless
  `--unset` is used.

Options:

- `--unset`: Unset the named root. Do not provide a composite ID with this
  option.

The root named `main` is the composite used by default by commands that accept
`--composite`. Setting `main` does not select a composite version; if the
composite has no current version in history, commands will require an explicit
composite or version reference.

**Important:** Root changes are saved with the design and are not part of undo/redo history.

Examples:

```bash
poietic set-root main 10
poietic set-root bookmarks 12
poietic set-root --unset bookmarks
```


## Info Command

Get information about the design.

Usage:

```bash
poietic info [--design <design>] [--composite <composite>]
```

Options:

- `--composite <composite>`: Composite or composite version ID. Default:
  current main composite version.

The command reports design counts and, when a composite version is selected,
information about that version, its contents and simulation time settings. It
also lists all design roots with their composite IDs. History point counts
describe the active undo/current/redo chain.


## List Command

List design entities and composite content – a command group for design views.

Run `poietic list --help` to see the available views – sub-commands.

Every view supports structured output with `--json` and more details with `--verbose`.

**Design-level views:**

- `composites`: List composite IDs, sorted by ID.
- `versions`: List composite version IDs, sorted by ID.
- `history`: List history point IDs for undo and redo.
- `roots`: List named root composites with their composite IDs. Roots are an
  advanced, system-level mapping.

**Composite views:**

- `objects`: List all objects in groups: unstructured objects, nodes and edges.
  Each entry contains object ID, object type name and object name.
- `names`: List only names of objects.
- `formulas`: List arithmetic formulas in the form `name = formula`, for
  example `growth_goal = capital * 0.1`.
- `graphical-functions`: List graphical function points.
- `pseudo-equations`: List equations for stocks.

Options for composite views:

- `--composite <composite>`: Selects the composite or composite version to list. If not provided,
  current version of the main composite will be listed.
- `--type <object_type>`: Filter objects by their object type.

Examples:

```sh
poietic list composites
poietic list objects --type Stock
poietic list formulas --composite 2
poietic list roots
```

## Inspect Command

Describe a design object.

Usage:

```sh
poietic inspect [--design <design>] [--json] [--verbose] [--composite <composite>] <reference>
```

Arguments:

- `<reference>`: ID or a name of an object to be described.

Options:

- `--composite <composite>`: Composite or composite version ID to get the object
  from. Default: current main composite version.
- `--verbose`: Show more detailed object information.

With `--json`, `inspect` returns a typed object result with the stored attributes,
a nested topology object and variant-encoded attribute values. See
[Structured Output](StructuredOutput.md).

The text output is grouped into an object section and an attributes section.
Stored attribute values and details of the object type are shown.

Example:

```
% poietic inspect depreciation

Object

Type                    : FlowRate
Object ID               : 6
Version ID              : 5
Topology                : node
Traits                  : Name, Color, Formula, FlowRate, ComputedValue, NumericValue, DiagramBlock
Normalized Name         : depreciation
Display Name            : depreciation

Attributes

name                    : depreciation
color                   : (no value)
formula                 : {capital} / {capital_lifetime}
priority                : 0
...
```


## Import Command

Import a design or an extracted design fragment into a composite version.

Usage:

```sh
poietic import [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] [--identity <identity>] <file-name>
```

Arguments:

- `<file-name>`: Path to a poietic design or an extracted design fragment.

Options:

- `--composite <composite>`: Composite or composite version ID to base the import
  on. If not provided, the current version of the main composite is used.
- `--append-history` / `--no-append-history`: Append the resulting version to
  history. Default: `--append-history`.
- `--identity <identity>`: Object identity mode. Values: `require`, `auto`,
  `new`. Default: `auto`.

The command imports the current main composite version from a source design, or
all objects from an extracted content-only fragment, into a new version of the
selected target composite.

Notes:

- With `--identity auto`, available object IDs are preserved and conflicting
  IDs are replaced by new ones. Use this when importing into a design that may
  already contain the extracted object IDs.
- With `--identity require`, the target design must not already contain objects
  with the imported object IDs.
- The imported content must contain only types the target design supports.
- Topology type of the imported objects (node, edge, unstructured) is determined
  by the target design object types.

Current shortcomings, which might be resolved in the future:

- Imported content has no way to specify edges between its objects and the target
  design objects.

See also: `auto-parameters` subcommand of `edit`.


## Validate Command

Validate the design or a single composite version.

Usage:

```sh
poietic validate [--design <design>] [--composite <composite>]
```

Options:

- `--composite <composite>`: Composite or composite version ID to validate.
  Default: current main composite version.

A valid design exits with status 0. An invalid design reports the issues and
exits with a non-zero status.


## Extract Command

Extract a composite version or a selection of objects as a content-only design
document.

The extracted document can be used as a standalone design or imported into
another design or another composite.

Usage:

```sh
poietic extract [--design <design>] [--composite <composite>] [--output <output>] [<references> ...]
```

Arguments:

- `<references>`: Object IDs or names to extract. Default: all objects in the
  selected composite version.

Options:

- `--composite <composite>`: Composite or composite version ID to extract from.
  Default: current main composite version.
- `-o, --output <output>`: Output path. Default or `-` is standard output.

When references are provided, nodes and unstructured objects are included.
An edge is included only when the edge itself and both of its endpoints are
selected. Multiple references to the same object are treated as one.

The extracted document contains only the selected objects. It does not include
other composite versions, roots or history.

Examples:

```sh
# Extract all objects from one composite version
poietic extract --design model.poietic --composite <composite> --output alternative.poietic

# Extract a selection into a fragment
poietic extract --design model.poietic --output fragment.poietic <object-reference> ...

# Import the fragment into another design
poietic import --design other.poietic --identity auto fragment.poietic
```


## Run Command

Run the simulation and generate output.

Usage:

```
poietic run [--design <design>] \
    [--start-time <start-time>] \
    [--final-time <final-time>] \
    [--time-step <time-step>] \
    [--solver <solver>] \
    [--output-format <output-format>] \
    [--json] \
    [--verbose] \
    [--inline-result] \
    [--variable <variable> ...] \
    [--all-variables] \
    [--name-format <name-format>] \
    [--parameter <parameter> ...] \
    [--composite <composite>] \
    [--output <output>]
```

Options:

- `--start-time <start-time>`: Initial time. Overrides the design-specified
  initial time.
- `--final-time <final-time>`: Final simulation time. Overrides the
  design-specified final time.
- `-s, --steps <steps>`: Maximum number of steps to run before final time is
  reached. Deprecated.
- `-t, --time-step <time-step>`: Time step. Overrides the design-specified time
  step.
- `--solver <solver>`: Type of solver to use. Default: `euler`.
- `-f, --output-format <output-format>`: Output format, see below.
- `--json`: Produce a structured command result.
- `--verbose`: Show detailed text output.
- `--inline-result`: Include the simulation result in the JSON response. Only
  valid with `--json` and without `--output` or `--output-format`.
- `-V, --variable <variable>`: Variables to observe in the output. If not
  specified: time plus all object variables.
- `--all-variables`: Include internal and all built-in variables when no
  `--variable` is given.
- `--name-format <name-format>`: Format of output variable names. Values:
  `normalized`, `display`. Default: `display`.
- `-p, --parameter <parameter>`: Override a node value ('name=value'). Stocks
  get a new initial value; other nodes are currently affected only at t=0 and
  then recomputed from their formula.
- `--composite <composite>`: Composite or composite version ID to run. Default:
  current main composite version.
- `-o, --output <output>`: Output path. Default or `-` is standard output. With
  `--json`, a file path is required unless `--inline-result` is used; `-` is
  rejected.

Output formats:

- `csv`: Create a CSV file where columns represent either built-in variables
  (such as time) or the value of one simulation object (stock, flow, auxiliary).
  Column names are object or variable names. A row is a simulation step.
- `gnuplot`: Create an output for chart objects, one gnuplot file per chart,
  to be processed later by [gnuplot](http://gnuplot.info).
- `json`: Create a column-oriented simulation document with `time_settings` and
  `columns`. Each column has `name`, `type`, and `values`. The type is `double`
  or `variant`; variant values use the standard variant encoding.

With `--json`, `run` produces the standard structured command result. When the
simulation is written to a file, the result carries `path` and `format`.
With `--inline-result`, the result carries `time_settings` and
typed `columns` directly. The `json` content format is independent of `--json`
and can be written to a file or standard output like the other formats. See
[Structured Output](StructuredOutput.md).


### Simulation Defaults

The `run` command is trying to get simulation defaults contained within the
design. The defaults are stored in a singleton object of type `Simulation`.
Run the metamodel command for more information about the list of options
that can be set for the simulation defaults:

```bash
poietic metamodel Simulation
```


### Gnuplot Output

To process the generated gnuplot files run: `gnuplot *.gnuplot`.


## Editing Commands

There are multiple commands for model editing:

- `set`: Set attribute values of an object
- `unset`: Remove attribute values from an object
- `undo`: Undo the last change or return to a selected history point
- `redo`: Redo the last undone change or return to a selected history point
- `add`: Create a new node or an unstructured object
- `connect`: Create a new connection (edge) between two nodes
- `remove`: Remove an object – a node or a connection
- `auto-parameters`: Automatically connect parameter nodes: connect required, disconnect unused
- `layout`: Lay out objects
- `align`: Align objects on canvas
- `prune-history`: Remove versions of a composite from the history
- `create-composite`: Create a new composite
- `remove-composite`: Remove a composite with all of its versions

All edit commands support `--json` and `--verbose`; see [Structured Output](StructuredOutput.md).

Most edit commands accept:

- `--composite <composite>`: Composite or composite version ID to base the edit
  on. If not provided, the current version of the main composite is used.
- `--append-history` / `--no-append-history`: Append the resulting version to
  history. Default: `--append-history`.

All edit commands alter the history which can be reversed. The editing commands
are not destructive to the design, simply use `undo` and `redo` edit commands
to revert undesired changes. Root assignments made by
`create-composite --set-main` are outside history and are not reversed by
`undo`.


### Set Attribute Command

Set one or more attribute values of an object.

Usage:

```sh
poietic edit set [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] <reference> <assignments> ...
```

Arguments:

- `<reference>`: ID or a name of an object to be modified. See the section
  about object references for more information.
- `<assignments>`: One or more attribute assignments in the form
  `attribute=value`.

The type of the attribute is determined by the object type. The following rules
apply:

- If the type is a string, the value is used as-is.
- If the type is numeric or boolean, the value must be convertible to the type.
- If the type is a point, the value is `[x, y]`, for example: `"[100, 0]"` for
  a point at `x=100` and `y=0`.
- If the type is an array, then the value string is a JSON representation of
  the array, for example: `"[10, 20, 30, 40]"`

Examples:

```sh
poietic edit set account formula=100 color=azure
poietic edit set account position="[100, 150]"
```

### Unset Attribute Command

Remove one or more attribute values from an object.

Usage:

```sh
poietic edit unset [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] <reference> <names> ...
```

Arguments:

- `<reference>`: ID or a name of an object to be modified.
- `<names>`: Names of the attributes to remove.


### Undo Command

Undo the last change or return to a selected history point.

Usage:

```sh
poietic edit undo [--design <design>] [--composite-version <composite-version>] [--history-point <history-point>]
```

Options:

- `--composite-version <composite-version>`: Return to the nearest history point
  selecting the given composite version.
- `--history-point <history-point>`: Return to the given history point.

The two target options are mutually exclusive. Without either option, the last
change is undone. Undone points are preserved until a new change is made. The
command prints the reached history point and main composite version.

### Redo Command

Redo the last undone change or return to a selected history point.

Usage:

```sh
poietic edit redo [--design <design>] [--composite-version <composite-version>] [--history-point <history-point>]
```

Options are the same as for `undo`. Without a target option, the next undone
change is redone. The command prints the reached history point and main
composite version.


### Add Object Command

Create a new node or an unstructured object.

Usage:

```sh
poietic edit add [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] <type-name> [<attribute-assignments> ...]
```

Examples:

```
poietic edit add Stock name=account formula=100
poietic edit add FlowRate name=expenses formula=50
```

Arguments:

- `<type-name>`: Type of the object to be created.
- `<attribute-assignments>`: Attributes to be set in form 'attribute=value'.

To get a list of types that can be created, run:

```sh
poietic metamodel
```

To get more information about the type and its attributes, run:

```sh
poietic metamodel TYPE_NAME
```

For example:

```sh
poietic metamodel Stock
poietic metamodel DesignInfo
```

### Connect Command

Create a new connection (edge) between two nodes.

Usage:

```sh
poietic edit connect [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] <type-name> <origin> <target> [<attribute-assignments> ...]
```

Arguments:

- `type-name`: Type of the connection to be created
- `origin`: Reference to the connection's origin node
- `target`: Reference to the connection's target node
- `<attribute-assignments>`: Optional attributes in the form `attribute=value`

See section about Object References for more information. Attributes can also be
set after creation with the `edit set` command.


### Remove Command

Remove an object – a node or a connection.

Usage: 
```sh
poietic edit remove [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] <reference>
```

Arguments:

- `reference`: Object to be removed. See Object References for more information.

If the object is a node and there are any edges connected with the node, then
all the edges are removed as well.

### Auto-Parameters Command

Automatically connect parameter nodes: connect required, disconnect unused.

```sh
poietic edit auto-parameters [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] [--verbose]
```

Options:

- `--verbose`: Print IDs of created and removed edges.

The Stock and Flow model requires that all parameters used in formulas
must be connected to their corresponding nodes. Moreover, there must be no
connected parameters that are not used in the model. If this requirement is not
satisfied, the simulation planning/validation fails and it will be not
possible to simulate it. This is a design principle, not a fussiness of the
simulation planner.

This command connects the required parameter nodes and removes connections
from the nodes that are not used in the formulas.

### Layout Command

Lay out objects in 2D space.

_Note_: This is a preview feature. Use with caution.

Usage:

```sh
poietic edit layout [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] [--layout <layout>] [<references> ...]
```

Arguments:

- `references`: Objects to be laid out. If not specified, then all objects
  with a position attribute or with the DiagramBlock trait are considered.

Options:

- `--layout`: Type of the layout to use.

Currently there is only one layout style: `circle`, which lays out the nodes
in a circle in order as specified.

### Align Command

Align objects on canvas.

_Note_: Preliminary functionality, a preview of a possibility. Might not
function to full satisfaction.

Usage:

```sh
poietic edit align [--design <design>] [--composite <composite>] [--append-history] [--no-append-history] <mode> [--spacing <spacing>] <references> ...
```

Arguments:

- `mode`: Alignment mode – see below.
- `references`: Objects to be aligned.

Options:

- `--spacing <spacing>`: Spacing between objects (default: 10.0).

Alignment modes:

- Alignment: `left`, `center-horizontal`, `right`, `top`,
  `center-vertical`, `bottom`
- Offset: `offset-horizontal`, `offset-vertical`
- Spread: `spread-horizontal`, `spread-vertical`


### Prune History Command

Remove all versions of a composite except the kept version. The kept version
defaults to the current version. Other composites remain untouched.

Usage:

```sh
poietic edit prune-history [--design <design>] [--composite <composite>] [--keep <keep>]
```

Options:

- `--composite <composite>`: Composite or composite version ID to prune. If not
  provided, the main composite is used.
- `--keep <keep>`: Composite version ID to keep. Default: current version of the
  selected composite.


### Create Composite Command

Create a new composite.

Usage:

```sh
poietic edit create-composite [--design <design>] [--id <id>]
                              [--set-main | --no-set-main]
```

Options:

- `--id <id>`: Create a composite with given ID.
- `--set-main` / `--no-set-main`: Set the new composite as the main composite.
  Default: `--no-set-main`.

By default the new composite is unrooted and any existing main composite stays
unchanged. Setting main is a root change, not a history change, and is not
undone by `edit undo`. The new composite version is still added to history like
other edit commands.


### Remove Composite Command

Remove a composite with all of its versions.

Usage:

```sh
poietic edit remove-composite [--design <design>] <references> ...
```

Arguments:

- `<references>`: IDs of composites to be removed.


## Metamodel Command

Show information about the metamodel and object types.

Options:

- `-f`/`--output-format`: Human-readable output format. Available: `text`
  (default), `markdown` and `html`.
- `--json`: Produce a structured command result. The content kind is `metamodel`
  for the full metamodel and `object_type` for a single requested type.
- `--verbose`: Show detailed text output.

Usage:

```sh
poietic metamodel [--output-format <output-format>] [--json] [--verbose] [<object-type>]
```

If `object-type` is provided, then the command lists all attributes of the 
object type and their description. If `object-type` is not provided, then the
command lists all object types and constraints.

Example output of `poietic metamodel` (trimmed):

```
TYPES AND COMPONENTS

DesignInfo (unstructured)
    title (string)
        - Design title
    author (string)
        - Author of the design
    ...
...

Stock (node)
    name (string)
        - Object name
    color (string)
        - Colour name
    formula (string)
        - Arithmetic formula or a constant value represented by the node
    allows_negative (bool)
        - Flag whether the stock can contain a negative value
    position (point)
    ...
...

FlowRate (node)
    name (string)
        - Object name
    color (string)
        - Colour name
    formula (string)
        - Arithmetic formula or a constant value represented by the node
    position (point)
    ...
...

Simulation (unstructured)
    initial_time (double)
        - Initial simulation time
    time_delta (double)
        - Advancement of time for each simulation step
    end_time (double)
        - Final simulation time
    steps (int)
        - Number of steps the simulation is run by default [deprecated]
    solver_type (string)
        - Solver type name

...

```

Output of `poietic metamodel Stock`:

```
Stock (node)
    name (string)
        - Object name
    formula (string)
        - Arithmetic formula or a constant value represented by the node.
    allows_negative (bool)
        - Flag whether the stock can contain a negative value.
    position (point)
    z_index (int)
```

Try:

```
poietic metamodel Flow
poietic metamodel Stock
poietic metamodel DesignInfo
poietic metamodel Simulation
```

Create a `metamodel.html` file with full description of currently available
metamodel:

```
poietic metamodel -f html > metamodel.html
```


## Features Command

List built-in expression and simulation features.

Usage:

```sh
poietic features [--json] [--verbose]
```

The command reports:

- the expression operators, highest precedence first;
- built-in functions with arguments, return type and description;
- built-in simulation variables with type and description.


## Write Graphviz Dot File Command

Write a [Graphviz](https://graphviz.org) DOT document.

_Note:_ This command is not using Graphviz directly, it just generates content
that is processable by the Graphviz toolkit.

Usage:

```sh
poietic write-dot [--design <design>] \
                    [--json] \
                    [--verbose] \
                    [--name <name>] \
                    [--output <output>] \
                    [--label-attribute <label-attribute>] \
                    [--missing-label <missing-label>] \
                    [--composite <composite>]
```

Options:

- `-n, --name <name>`: Name of the graph in the output (default: output)
- `-o, --output <output>`: Output path. Default or `-` is standard output.
- `-l, --label-attribute <label-attribute>`: Node attribute that will be used
   as node label (default: id).
- `-m, --missing-label <missing-label>`: Label used if the node has no label
   attribute (default: `(none)`)
- `--json`: Produce a structured command result.
- `--verbose`: Show detailed text output.
- `--composite <composite>`: Composite or composite version ID.

With `--json`, `--output <file>` is required and the result carries `path` and
`format`. The content kind is `diagram`. Without `--output`, DOT is written to
standard output.

Practical options:
- Use `-l name` to display node name
- Use `-l formula` to display arithmetic formula of the node.

If you have Graphviz installed, then to process a generated file:

```sh
poietic write-dot --output diagram.dot -l name
dot -Tpng -o diagram.png diagram.dot
```

This will create a `diagram.png` file with the design diagram.


## Export SVG Command

Export design as an SVG diagram.

Usage:

```sh
poietic export-svg [--design <design>] [--json] [--verbose] [--output <output>] [--pictogram-scale <pictogram-scale>] [--pictogram-line-width <pictogram-line-width>] [--zoom <zoom>] [--composite <composite>] [--pictograms <pictograms>]
```

Options:

- `-o, --output <output>`: Output path. Default or `-` is standard output.
- `--json`: Produce a structured command result.
- `--verbose`: Show detailed text output.
- `--pictogram-scale <pictogram-scale>`: Scale of pictograms (default: 0.5).
- `--pictogram-line-width <pictogram-line-width>`: Scale of pictograms (default: 1.0).
- `--zoom <zoom>`: Zoom level in % (default: 100.0).
- `--composite <composite>`: Composite or composite version ID. Default: current main composite version.
- `--pictograms <pictograms>`: File with pictogram collection.

With `--json`, `--output <file>` is required and the result carries `path` and
`format`. The content kind is `diagram`. Without `--output`, SVG is written to
standard output.

Pictograms are created by the `pictogram` tool in the [Diagramming](https://github.com/openpoiesis/poietic-diagram))
package.

## Future

The tool is currently using only one domain: PoieticFlows, however it serves two distinct
purposes. One is model editing and the other is simulation or domain-specific
functionality. It should be split into two tools, one part of the PoieticCore
and the other part of PoieticFlows, or in the future, other packages with
simulation capabilities.

The nice to have commands and functionalities:

- `repair` – attempt to repair a broken design or a design of older versions
- `compare` or `diff` – compare two designs
- `merge` merge two or more designs, with rules and conflict resolution
- `edit change-type` – change object type
- structured JSON output for the remaining commands

