# Check recursive path branches at both endpoints

A direct split on the last introduced argument in full cubical mode
can expose the fields of a recursive path constructor and a fresh
interval point. Keep the full path application in the substitution.
The evaluator selects the path branch only in the interior. At an
endpoint, path application already computes the appropriate field.

Use the existing interval boundary obligations at each clause body.
At each endpoint the required result is the function being defined
applied to the corresponding recursive field in place of the last
argument. Both fields must be fresh variables of the constructor.
Leave paths between earlier point constructors unsupported here.
Index unification and emptiness checks still do not split a higher
inductive type. Composition on arbitrary higher inductive types
remains open.

The chapter 45 truncation recursor now checks. On a separate recursor,
Agda 2.8.0 and agx both compute the point rule and the interior rule.
Both reject omitting the path branch, returning the left recursive
call on the right boundary, and recursing on the original path
application. The downstream module reaches the dependent eliminator
of the empty type at line 125.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#recursive-path-splits)
