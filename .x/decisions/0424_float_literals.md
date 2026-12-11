# Parse floating-point literals and refuse them in the checker

The agda2hs `Double` instances write `primFloatMinus 0.0 x`. The lexer
keeps `0`, `.`, and `0` as adjacent tokens, and the grammar refused the
sequence as an unsupported literal. It now reads adjacent digits, a
point, and digits as one `Float` node over the three tokens, including a
negative integer part. A spaced or dangling point keeps its other
meanings. The checker has no `FLOAT` builtin yet and reports
`unsupported: floating-point literals`, so a float literal is never taken
for a natural number or accepted.

Grammar cases keep two literals in an application, a parse case refuses a
dangling point, and a pattern case checks the refusal. Both agda2hs modules
now parse; they stop at erasure in the checker as before.
