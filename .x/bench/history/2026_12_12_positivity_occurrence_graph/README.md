# Positivity on upstream's occurrence graph

[Decision 0588](../../../decisions/0588_positivity_occurrence_graph.md)
replaces the reachability check with upstream's occurrence graph. It adds
argument nodes, the six-element occurrence semiring, stored occurrences
for functions, and normal constructor types. Positivity runs on every
datatype and record group, and now on the functions linked to them.

Cachegrind instruction counts of release builds of `456012b8`, with and
without the change, `--jobs 1`, on a dedicated 32-vCPU Blacksmith testbox.
Each pair printed identical output with the same exit status.

| Workload | Instructions M, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: |
| `Data/Nat/Properties` | 2,475.6 / 2,498.3 (+0.92%) | 90 / 90 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,392.5 / 3,429.1 (+1.08%) | 106 / 105 |
| `Data/List/Properties` | 4,265.8 / 4,292.9 (+0.64%) | 124 / 124 |
| `Algebra/Lattice/Properties/BooleanAlgebra` | 1,424.8 / 1,441.7 (+1.18%) | 58 / 58 |
| agda-categories `Categories/2-Category` | 39,617 / 39,748 (+0.33%) | 490 / 497 |

The first version put every function created while a group was open into
the group. `Function.Bundles` declares its records inside a parameterised
module, so their groups stayed open over hundreds of module copies. It also
counted the globals of modules imported meanwhile, and solved each target
with a fresh array of every node. `Categories/Category/Construction/Path`
then took 39.1 G instructions on an M-series laptop instead of 1.22 G. Three
changes brought it back to 1.23 G: only functions linked to a datatype of the
group by mentions take part, imports advance the group's start, and the
backward searches share one array and reset only what they reached.

[Samples](instructions.csv)
