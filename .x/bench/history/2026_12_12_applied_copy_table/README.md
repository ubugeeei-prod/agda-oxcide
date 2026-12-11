# Module-application copies in a dense table

Since `c70e0b2`, every definition that applying a module makes is recorded
with the definition it copies, so that an unfolding clause can follow a copy
to its opaque original. The record was an `Ids` hash table that started with
16 buckets. The standard library applies modules tens of thousands of times,
so the table grew through many resizes. Its buckets went through
`caml_modify` and were promoted by the minor GC. The
[regression bisect](../2026_12_12_regression_bisect/README.md) measured
`c70e0b2` at +0.6% to +1.3% instructions. Copy ids are dense definition ids,
so an int array indexed by id, grown by doubling and with −1 for other ids,
records them with plain stores.

The same representation for the parameter counts of `1e8754d` was measured
and rejected. Only definitions of parameterized modules enter that table, so
an array that grows to the largest declared id cost 0.12% to 0.34% more
instructions than the hash table, mostly in `pool_sweep` and array creation.

Release builds at `b321035` (the [option defaults](../2026_12_12_option_defaults/README.md))
and with this change, measured as in that comparison:

| Workload | Instructions M, before / after | Change | Task clock ms, before / after |
| --- | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 2,424.2 / 2,410.6 | −0.56% | 171.7 / 170.5 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,312.4 / 3,290.2 | −0.67% | 233.0 / 231.8 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1,396.9 / 1,389.3 | −0.55% | — |
| `Data/List/Properties.agda` | 4,099.0 / 4,082.5 | −0.40% | — |

The task-clock medians of 9 alternating runs differ by less than their
spread. Peak RSS is unchanged. Every workload and all 1,187 standard-library
modules gave the same output and exit status. A unit test reaches each
growth case of the table.

[Instruction samples](instructions.csv) · [Task-clock samples](task_clock.csv)
