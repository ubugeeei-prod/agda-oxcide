# 0259 Check builtin integers

Embed `Agda.Builtin.Int`. The integer builtin requires a datatype with
two distinct unary constructors, each from `Nat`. The two constructor
pragmas designate the nonnegative and negative-successor forms.

Check the signature of `primShowInteger` against the registered integer
and string types. Reduce it on a constructor and natural magnitude.
A metavariable in the magnitude can trigger a retry when solved.
For the negative constructor, subtract the magnitude from minus one
so the full range admitted by the natural representation fits the
signed machine integer representation.

The colocated proofs cover zero, an ordinary negative integer, and
the most negative value this representation can display.

[Corpus and timing results](../bench/history/2026_12_11_builtin_integers/README.md)
