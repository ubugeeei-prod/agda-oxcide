# Coinduction

Cases for the Agda user manual page `language/coinduction`. Copattern
cases use `--guardedness`. Musical cases use `Agda.Builtin.Coinduction`,
which also requires `--guardedness`.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_copattern_stream` | accept | A coinductive stream record defined by copatterns |
| `ex02_stream_without_guardedness` | reject | The same corecursion fails without `--guardedness` |
| `ex03_split_and_merge` | accept | Corecursion through projections and inductive pairs |
| `ex04_bisimulation` | accept | A coinductive bisimulation proved by copatterns |
| `ex05_unproductive_copattern` | reject | A call under a projection is not guarded |
| `ex06_negative_occurrence` | reject | Coinductive records are positivity checked |
| `ex07_named_cons_on_rhs` | accept | A named coinductive constructor on right-hand sides |
| `ex08_match_on_cons` | reject | A coinductive constructor cannot be matched |
| `ex09_cons_not_guarding` | reject | A coinductive constructor does not guard corecursion |
| `ex10_copattern_cycle` | accept | Postfix copatterns guard the same definition |
| `ex11_copattern_lambda` | accept | Copatterns in a pattern lambda |
| `ex12_eta_directive_ignored` | accept | `eta-equality` on a coinductive record is ignored with a warning |
| `ex13_no_eta_without_pragma` | reject | No eta for a coinductive record without `ETA` |
| `ex14_eta_pragma_colist` | accept | The `ETA` pragma forces eta for colists |
| `ex15_eta_pragma_safe` | reject | `--safe` refuses the `ETA` pragma |
| `ex16_musical_conat` | accept | `∞`, `♯_`, and `♭` define conaturals |
| `ex17_musical_unguarded` | reject | Forcing a suspension is not a structural decrease |
| `ex18_stream_processors` | accept | Mixed corecursion and recursion with stream processors |
| `ex19_bisimilar_conats` | accept | A coinductive family in the recommended form |
| `ex20_delay_inside_index` | accept | The discouraged `♯` inside an index is still accepted |

## agx status

Checked at the commit that added this chapter. agx refuses all 20 cases.
Cases ex01–ex15 stop at "unsupported: coinductive records". Cases
ex16–ex20 stop at "module not found: Agda.Builtin.Coinduction". None of
the 9 rejected cases is accepted.
