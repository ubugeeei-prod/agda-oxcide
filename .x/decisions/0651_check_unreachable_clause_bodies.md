# Type-check unreachable clause bodies

Agda 2.8.0 checks a clause's left- and right-hand sides even when an
earlier clause covers all its cases. Coverage reports `UnreachableClauses`
and the compiled definition uses the earlier clause. A recursive call
in the unused body does not become a call in the compiled definition.

After compiling coverage, check each unused ordinary clause against
the original function type with only its own patterns. Reuse the
partial-coverage mode so that missing cases elsewhere in its telescope
do not interfere. Check a copy of the node and discard its decision
tree. If the checker reaches its body, record the ordinary coverage
warning and count the source clause as checked. The original decision
tree still drives evaluation and termination checking. A clause whose
patterns cannot reach a body, or whose auxiliary declarations require
separate checking, keeps the current unchecked-clause error.

The owned cases check the first clause's computation, a redundant
recursive clause, a clausal lambda, a type error in an unused body,
and the fatal warning setting. The upstream inventory now checks
`Issue6325.agda` end to end along with the expected warning positions
in `Unreachable`, `Issue2243`, and `Issue3972`.
In the 3,000-case seeded coverage differential, unreachable-clause
rejections of Agda-accepted inputs fall from 52 to 16.

[Agda coverage checking](https://agda.readthedocs.io/en/v2.8.0/language/coverage-checking.html)

[Clause checking and standard-library measurements](../bench/history/2026_12_12_unreachable_clauses/README.md)
