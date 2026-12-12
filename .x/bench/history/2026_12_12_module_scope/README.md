# Module scope checks

For [decision 0763](../../../decisions/0763_module_scope_coverage.md),
use OxCaml 5.4.0+ox with Dune's development profile on Darwin arm64.
Each fresh `agx check --jobs 1` process receives the same path 16 times.
Verify the exit status and every definition count. Alternate the build
order, discard the first pair and report medians of nine pairs measured
by `/usr/bin/time -lp`.

## Public projections

Use modules A and B from the overloaded projection case in
`imports_test.ml`. Repeat a module D that opens both publicly and its
two projection uses `first` and `second` with suffixes 0 through 95.
Agda 2.8.0 accepted this input. Each build reported 198 definitions.
The three-projection regression has no successful baseline.

From `a32491f9` to the public opening fix, median wall time was unchanged
at 0.07 s and user time at 0.05 s. Peak RSS increased from 22,085,632 to
22,396,928 bytes. [Raw measurements](fields.csv)

## Instance applications

Use the syntax declaration case from `applied_modules_test.ml` with the
instance for 2. Repeat the instance module application and the equality
to 5 with suffixes 0 through 95 on N and test. Agda 2.8.0 accepted the
source. Each invocation printed 290 definitions per input.

Compared with the projection fix, the section parameter change kept
median wall time at 0.06 s and user time at 0.04 s. Peak RSS fell from
21,774,336 to 21,708,800 bytes. Both comparisons measure successful
controls and establish no speedup. [Raw measurements](instances.csv)
