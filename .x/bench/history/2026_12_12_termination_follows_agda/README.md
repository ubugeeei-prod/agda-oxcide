# Termination as Agda 2.8.0 checks it

[Decision 0592](../../../decisions/0592_termination_follows_agda.md) makes
the termination checker reduce away calls that select a non-recursive
clause, check each strongly connected component by itself, count orders as
Agda's `Order` does, and close call graphs with Agda's least informative
calls.

The workload checks six standard-library roots in one process with
`--jobs 1`: `Data/Nat/Properties`, `Data/List/Properties`,
`Data/Integer/Properties`, `Data/Vec/Properties`, `Data/Fin/Properties`,
and `Data/Nat/DivMod`. Both builds accept all six with identical output.
Before is `a2088b30`; after is the change, with a group of one function
skipping the component scan. Dev builds of OxCaml 5.4.0-ox9 on an Apple M5
Pro with macOS 26.4.1, five alternating fresh-process samples each after
one warmup. Other lanes loaded the machine, so wall times are not
comparable; retired instructions and CPU time are.

| Lane | Median instructions M | Median user CPU s | Median peak RSS MiB |
| --- | ---: | ---: | ---: |
| before | 28,843 | 4.28 | 225.5 |
| after | 28,944 (+0.35%) | 4.34 | 201.9 (−10.5%) |

An intermediate build that read every group's clauses for components,
including groups of one function, raised the peak RSS to about 244 MiB;
reading them only for groups of several functions removed that.

[Samples](stdlib_samples.csv)
