# Build abstraction equations in argument order

Build the equality proposition through one helper shared by `with … in` and
`rewrite`. The helper applies builtin equality to the universe, the carrier,
the left term, and the right term. The callers specify endpoints by name.
The application pipeline builds the existing four Core application nodes.

The pinned checker produced byte-identical 32,795-byte HIR for
`abstraction.agda`, which exercises both forms. The elaboration suite and
Agda 2.8.0 check passed. In six alternating fresh-process pairs, median
retired instructions were 46.94 million before and 46.91 million after.
Median peak RSS was 8.0 MiB in both builds at one-decimal precision. Other
builds ran on the host, so the wall-clock samples provide no speedup claim.
[Paired samples](../bench/history/2026_12_11_abstraction_equations/samples.csv)
