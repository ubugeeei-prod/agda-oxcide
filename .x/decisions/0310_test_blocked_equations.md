# Test when blocked equations determine a solution

Add evaluator and unifier cases at the blocked equation boundaries from
`98873bd`. Recover a natural addend from successors over a matching
neutral tail. Require a postponed equation when the right addend can
still reduce or when the head or second addend fails to match. A
separate fixture with five source-level arithmetic definitions checked
with both upstream Agda 2.8.0 and `agx`.

Compare blocked calls through literal splits with both constant results
and clauses that can return the original blocked application. Exercise
the first and last literal keys and the gaps around them. Check that
erased witnesses fill only eligible, in-scope goals during solving, in
either orientation.
[Agda irrelevance rules](https://agda.readthedocs.io/en/latest/language/irrelevance.html)

Of the 579 variants in the targeted replay of `unify.ml`, 37 previously
passing variants failed with the new tests. Two timed out after changing
the recursion that counts fields in a constructor branch.
`./x check` passed 1,089 native tests and 109 specifications.

Both full runs used `./x mutate agda-oxcide/semantics/core` with
the default timeout and colocated tests.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `98873bd` | 1,392 | 866 | 13 | 513 |
| Blocked equation cases | 1,392 | 919 | 15 | 458 |

The survivor list shrank by 39 variants in `unify.ml`, 13 in
`eval.ml`, and three in `term.ml`.
