# Test argument renaming and scope preservation

Compare the renamed term with an explicit expected body for a dense
inverse under nested binders. Assert that adjacent projection keys
remain distinct at field 4095 and that fields outside the supported
range are refused. Check that an application and a further projection
stay attached to an argument after its first projection is renamed.

Test frozen metavariables with distinct and repeated arguments. Check
the renamer's depth budget. The new cases exercise the public renaming
operations using terms that retain their argument positions.

In unification, keep a lambda binder when restricting a datatype
argument, and preserve the argument positions in a universe-level
solution after constructor specialization. Test out-of-scope and
frozen goals. Compare partial functions with different binder relevance
and compare a nested function that returns a captured variable with
one that returns its own argument.

Targeted replays detect 19 previously passing variants in renaming
and ten in the selected unification paths.

Both full runs used `./x mutate agda-oxcide/semantics/core`
with the default timeout and colocated tests.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `67a659f` | 1,392 | 1,029 | 15 | 348 |
| Renaming boundary cases | 1,392 | 1,058 | 15 | 319 |

The survivor list shrank by 17 variants in `rename.ml`, ten in
`unify.ml`, and two in `term.ml`. `./x check` passed 1,111 native
tests and 109 specifications.
