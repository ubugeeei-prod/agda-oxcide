# S-expressions

Read S-expressions as Dune writes them: bare atoms, quoted atoms with
backslash escapes, parenthesized groups, and `;` comments to the end of a
line. `parse` reads exactly one value and `parse_many` every value of a file.

The reader is a loop with an explicit stack of the groups that are still open,
so the nesting depth of the input never becomes the depth of the call stack.
Depth and the number of values are bounded; reaching a bound raises
`Resource_exhausted`, distinct from `Error`, which carries the byte offset of
malformed input. An unclosed group is reported at its opening parenthesis.

The safe model is the same loop over a token list. It proves that a written
sequence of values is read back unchanged, in any state and before any
further input, and that a group left open or closed once too often is
refused. It takes tokens as given: splitting text into atoms and comments and
the resource bounds are covered by the named cases.
