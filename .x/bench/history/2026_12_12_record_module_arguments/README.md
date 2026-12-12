# Record module arguments

Compare `4a9bb909` with [decision 0777](../../../decisions/0777_record_module_arguments.md)
on Darwin arm64 with OxCaml 5.4.0+ox and the Dune development profile.
The source uses `--erasure --no-projection-like`, imports the builtin
naturals with Nat renamed to ℕ, booleans and equality, and repeats
the last two lines with suffixes 0 through 95.

```agda
record Source (A : Set) : Set where
  field value : A
record Target (A : Set) : Set where
  field value : A
open Source
sample0 : Target ℕ
sample0 = record { Source (λ where .value → 1) }
```

Agda 2.8.0 accepted this source. Each fresh `agx check --jobs 1`
received the same path 16 times and reported 390 definitions per file.
Alternate the builds, discard one warm-up pair and measure nine pairs
with `/usr/bin/time -lp`.

Median wall and user times held at 0.05 and 0.04 s. Median peak RSS
rose from 20,889,600 to 21,069,824 bytes. Median instructions retired
fell from 531,085,560 to 530,011,303. [Raw pairs](samples.csv)
