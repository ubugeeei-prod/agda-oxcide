# Positivity on written constructor types, POLARITY pragmas, and sized indices

The positivity series reads constructor types as written. It also reads
POLARITY pragmas and counts a sized index as a parameter. The decision is
recorded in
[0635](../../../decisions/0635_positivity_written_types_polarity_and_sizes.md).

Cachegrind counted instructions on a dedicated 32-vCPU Blacksmith testbox. Each
workload ran once, single-threaded, with `--no-libraries` and the fixture's
includes. Both builds are release builds: `37ccab2c`, and the same tree with
the series applied. Each pair printed identical output with the same exit
status. The sized workload stops at the same rejection in both builds.

| Workload | Instructions M, before / after |
| --- | ---: |
| `Data/Nat/Properties` | 2,610.6 / 2,611.9 (+0.05%) |
| `Data/List/Properties` | 4,748.3 / 4,750.2 (+0.04%) |
| `Codata/Sized/Colist/Properties` | 7,967.1 / 7,971.2 (+0.05%) |
| `Algebra/Lattice/Properties/BooleanAlgebra`, before the pragma scan change | 1,515.8 / 1,515.9 (+0.00%) |
| agda-categories `Categories/2-Category`, before the pragma scan change | 45,592.4 / 45,591.4 (-0.00%) |

The first version cost 0.41%, 0.23%, and 0.38% on the first three workloads.
Two changes account for that cost:

- Every constructor field was normalised again from its written type.
  Now a field is read as written only when it mentions a definition created
  since the group opened.
- Every block split each of its pragmas into words to look for POLARITY.
  Now it compares the first word in place.

Peak RSS did not change by more than 0.5 MiB.

[Samples](instructions.csv)
