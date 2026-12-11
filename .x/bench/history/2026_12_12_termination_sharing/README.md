# Keeping unchanged subterms in the termination checker

The termination checker shifts and substitutes terms when it looks through
INLINE functions and when it eta-expands a clause over the rest of its type.
`Termination.shift` copied the whole term even when the shift was zero or
when a subterm had no variable to shift, and `substitute` copied every node.
In the 62-root batch of the
[parallel scaling measurement](../2026_12_12_parallel_scaling/README.md),
`Termination.shift` had 5.2% of the self time with `--jobs 1`. Both functions
now return a subterm unchanged when nothing in it moves. Terms are immutable,
so the result is the same term.

Cachegrind instruction counts of release builds of `632ccfa`, with and
without the change, on a dedicated 32-vCPU Blacksmith testbox. Each pair
printed identical output with the same exit status.

| Workload | Instructions M, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: |
| 62-root batch, `--jobs 1` | 154,800 / 133,495 (−13.8%) | 741 / 644 |
| `Data/Nat/Properties` | 2,424.7 / 2,423.0 (−0.07%) | 89 / 89 |
| `Data/List/Properties` | 4,129.1 / 4,127.2 (−0.05%) | 123 / 124 |
| `Algebra/Lattice/Properties/BooleanAlgebra` | 1,397.7 / 1,395.8 (−0.14%) | 57 / 57 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,308.8 / 3,305.7 (−0.09%) | 104 / 104 |
| agda-categories `Categories/2-Category` | 40,881 / 40,875 (−0.01%) | 497 / 497 |
| agda-categories `Categories/Diagram/SubobjectClassifier` | 1,560.2 / 1,560.7 (+0.03%) | 62 / 62 |

The single files barely reach these paths. This record does not isolate
which roots of the batch account for its saving.

[Samples](instructions.csv)
