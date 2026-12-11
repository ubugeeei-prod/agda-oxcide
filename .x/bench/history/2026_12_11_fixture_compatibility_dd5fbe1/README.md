# Pinned Agda fixture compatibility at dd5fbe1

The development checker completed all 2,919 checks at
`dd5fbe16671bf14f7de20709b7fb1d4f2f926a27` on 2026-12-11. It accepted
926 modules and returned 1,993 ordinary diagnostics. Every check completed:
no timeouts, resource refusals, I/O failures, internal errors, output-limit
hits, or process failures.

| Fixture | Accepted at b9fc2ca | Accepted at dd5fbe1 | Total | Outcomes |
| --- | ---: | ---: | ---: | --- |
| Agda standard library | 721 | 777 | 1,187 | [JSON](standard_library.json) |
| Cubical | 1 | 1 | 1,091 | [JSON](cubical.json) |
| agda-categories | 117 | 148 | 502 | [JSON](agda_categories.json) |
| agda2hs libraries | 0 | 0 | 103 | [JSON](agda2hs.json) |
| Agda primitive modules | 0 | 0 | 36 | [JSON](agda.json) |
| Total | 839 | 926 | 2,919 | |

All 839 modules accepted at the [previous run](../2026_12_11_fixture_compatibility_b9fc2ca/README.md)
were accepted again with the same exit status, stdout, and stderr. No module
was lost. The input order of every fixture is unchanged. The
[ordered comparison](comparison.json) lists all 87 new acceptances.

The standard library gained 56 modules. They include the AVL trees under
`Data.AVL` and `Data.Tree.AVL` (16 modules), the `Data.List.Relation.Binary.Sublist`
family with its solvers (10), `Relation.Binary.Indexed.Homogeneous` (5),
the state and writer monads in `Effect.Monad` (6), `Data.Container.Any`
and the container properties, `Data.Nat.Coprimality`, `Data.Nat.Primality`,
`Data.W`, `Function.Related`, the setoid permutation properties, the
transitive closure, and `Text.Regex.Base`.

agda-categories gained 31 modules. They include
`Categories.NaturalTransformation` and its core, equivalence, and natural
isomorphism modules, `Categories.Category.Instance.Cats`, `Groupoids`,
`DagCats`, and `One`, `Categories.Category.Product`,
`Categories.Category.Equivalence`, `Categories.Kan` and its duality, the
relative monad and comonad, `Categories.Functor.Properties`, and the
truncation, core, discrete, and connected-component functor instances.

The 1,993 diagnostics are 7 syntax diagnostics and 1,986 typing diagnostics,
against 262 and 1,818 at b9fc2ca. Of the modules with a syntax diagnostic
at b9fc2ca, 7 are now accepted, 248 now stop at a typing diagnostic, and 7
still stop at a syntax diagnostic. Of those with a typing diagnostic, 80 are
now accepted.

The run used a dedicated Blacksmith Testbox,
`tbx_01m9jf66bh3v0n158nc96tnwyc`, on the `blacksmith-32vcpu-ubuntu-2404`
runner: 32 AMD EPYC vCPUs, 113 GB of memory, Ubuntu 24.04.4, and Linux
6.6.141 on x86-64. The box checked out `dd5fbe1` with a clean working tree
and clean fixture checkouts. Its pinned switch reported `ocamlopt` 5.4.0+ox
and Dune 3.22.2. The run kept eight concurrent jobs with a 30-second
deadline and a 65,536-byte budget per output stream, and completed in
under two minutes. The b9fc2ca run used Apple Silicon macOS with three
jobs. The checker arguments, fixture revisions, and manifest digest match
that run. The [run metadata](results.json) records the compiler revision, fixture pins,
arguments, executable digest, and manifest digest.

```sh
nix run .#x -- --output compact --color never corpus --jobs 8 --output .tools/corpus_dd5fbe1
```
