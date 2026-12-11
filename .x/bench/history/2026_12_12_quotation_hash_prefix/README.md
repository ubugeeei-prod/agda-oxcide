# Rejected: a shorter hash prefix for the shared quotation table

This trial hashed the keys of the shared quotation table
([decision 0466](../../../decisions/0466_shared_quotation.md)) with
`Hashtbl.hash_param` in place of `Hashtbl.hash`, which reads up to 10
meaningful words from up to 256 blocks. It was not merged.

agda-categories `Categories/Adjoint/Monadic/Crude` is accepted with 608
definitions at `632ccfa`. On a dedicated 32-vCPU Blacksmith testbox it took
28.5 s with a 10.7 GiB peak RSS. `perf` attributed 22% of its time to
`caml_hash_exn` and the hash mixing functions, called from
`Eval.Quoted.hash_key`, and 45% to the collector. The DWARF call graph puts
the quotation under `Applied_modules.scope`, which normalizes the signatures
that module application copies.

Release builds of `632ccfa` with each hash, 2 runs, identical output:

| Hash | Crude wall s | Crude user s | Crude peak RSS GiB |
| --- | ---: | ---: | ---: |
| `Hashtbl.hash` (10, 256) | 28.55, 28.43 | 26.85, 26.66 | 10.66 |
| `hash_param 4 16` | 25.58, 24.64 | 23.92, 23.15 | 9.39 |
| `hash_param 2 4` | 23.88, 23.13 | 21.78, 21.69 | 10.04 |

Cachegrind instruction counts, one run each, identical output:

| Workload | `Hashtbl.hash` M | `hash_param 4 16` | `hash_param 2 4` |
| --- | ---: | ---: | ---: |
| agda-categories `Categories/2-Category` | 40,881 | 43,134 (+5.5%) | 39,163 (−4.2%) |
| agda-categories `Categories/Diagram/SubobjectClassifier` | 1,560.2 | 1,560.2 (−0.00%) | 1,560.2 (−0.00%) |
| 62-root standard-library batch, `--jobs 1` | 154,800 | 155,412 (+0.40%) | 155,412 (+0.40%) |
| `Data/Nat/Properties` | 2,424.7 | 2,424.7 (−0.00%) | 2,424.7 (−0.00%) |
| `Data/List/Properties` | 4,129.1 | 4,129.0 (−0.00%) | 4,129.0 (−0.00%) |

A shorter prefix makes each hash cheaper but lets more distinct values
collide, so a lookup can miss a value it could have reused and read it back
again. The middle setting lost more to misses on `2-Category` than it saved.

Collisions are not only a constant cost. `eval_test`'s case "should read a
repeated value back once as a shared subterm" builds a value graph whose
nodes differ only in a literal three blocks deep, and whose tree doubles at
each of 48 steps. With `hash_param 2 4` every node hashes alike, probing
gives up after eight slots, and the quotation reads the tree back node by
node: the test ran out of memory. A hash that reads less of the value turns
such graphs from linear into exponential work, so the change was dropped.

Crude's cost is the normalized copies themselves: the collector, the 10 GiB
heap, and hashing each node of those normal forms. Avoiding the normal forms
is a kernel change, and [decision 0466](../../../decisions/0466_shared_quotation.md)
lists the alternatives. A hash that stays complete but costs less, such as
one cached in each value at construction, would change the value
representation.

[Instruction samples](instructions.csv) · [Crude samples](crude.csv)
