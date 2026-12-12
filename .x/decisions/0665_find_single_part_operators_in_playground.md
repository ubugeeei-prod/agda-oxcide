# Find single-part operators in the playground

Derive an operator's source spelling from the document outline when its
declared name has one fixed part. For example `++` can open `_++_` and
`∎` can open `_∎`. Keep hover and definition lookup tied to the current
document revision and require a unique match across declared names and
operator spellings. Completion continues to offer the full declared name.

The phone browser test selects the diagnostic on the vector example,
moves to the infix `++`, and uses the Info and Jump buttons to verify that
both actions locate the declaration.
