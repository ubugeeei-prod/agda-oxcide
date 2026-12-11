# Parse reflection syntax and refuse it in the checker

Reflection code in the pinned fixtures did not parse: `quote`,
`quoteTerm`, and `unquote` in expressions reported `expected an
expression`, and `unquoteDecl`, `unquoteDef`, and `macro` blocks reported
an unsupported declaration. A lossless dump of all 2,919 fixture files
found 66 such files, including the standard-library reflection modules,
ring solver macros, and the cubical tactics.

The grammar now reads each reflection keyword as a `Quote` atom applied
like a function, `unquoteDecl x y = e` and `unquoteDef x = e` as an
`Unquote` declaration with its names and value, and `macro` as a
declaration block. `unquoteDecl data` remains a syntax error. The checker
has no reflection builtins, so it reports `unsupported: reflection` or
`unsupported: macros` and never accepts these forms. In the pinned corpus
these modules already stop earlier at the missing `Agda.Builtin.Reflection`
interface.

Parser cases keep the atoms and declaration names and refuse both
malformed declarations. Pattern cases check the three refusals. The pinned
conformance suite round-trips a reflection source through the lossless
dump. The parse of every fixture file now reports a syntax error for 26
files instead of 90.
