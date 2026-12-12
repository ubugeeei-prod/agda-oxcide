# Postulates and definitions in an instance block

Compare `e9223510` and [decision 0781](../../../decisions/0781_instance_block_opens.md)
with OxCaml 5.4.0+ox on Darwin arm64 using the Dune development profile.
Import the builtin naturals (Nat renamed to ℕ), booleans and equality.
Open the record outside the instance block for a successful control
in both builds. Repeat the last four lines for indices 0 through 95
with matching name suffixes and value, using indices 2i and 2i + 1
for the two types.

```agda
record Box (n : ℕ) : Set where
  field value : ℕ
open Box
instance
  postulate b0 : Box 0
  box0 : Box 1
  box0 .value = 0
```

Agda 2.8.0 accepted this source. Each `agx check --jobs 1` process
checked 16 repetitions of the path, reporting 291 definitions each
time. Alternate build order, discard one warm-up pair and record nine
pairs with `/usr/bin/time -lp`.

Median wall time stayed at 0.05 s and peak RSS at 21,217,280 bytes.
Median user CPU increased from 0.03 to 0.04 s at centisecond resolution.
Median instructions retired rose from 508,774,953 to 511,219,429
(+0.48%). [Raw pairs](samples.csv)
