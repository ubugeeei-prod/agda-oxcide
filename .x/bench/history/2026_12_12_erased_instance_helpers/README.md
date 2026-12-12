# Checking where helpers inside instances

Compare `b6c41d00` with [decision 0792](../../../decisions/0792_erased_instance_helpers.md)
on Darwin arm64 using the Dune development profile and OxCaml 5.4.0+ox.
Use `--erasure` and import the builtin naturals renaming Nat to ℕ,
booleans and equality. Repeat the instance block for indices 0 through
95, varying the suffix, type index and literal. Each helper has a
run-time signature so both builds can check the same input.

```agda
record Box (n : ℕ) : Set where
  field value : ℕ
make : {n : ℕ} → (@0 i : ℕ) → Box n
make _ = record { value = 1 }
instance
  box0 : Box 0
  box0 = make helper
    where
      helper : ℕ
      helper = 0
```

Agda 2.8.0 accepted this source. Each fresh `agx check --jobs 1`
process received 16 copies of the same path and printed 196 definitions
for each. Alternate build order, discard one warm-up pair and record
nine pairs with `/usr/bin/time -lp`.

Median wall time changed from 0.06 to 0.05 s at centisecond resolution.
User CPU stayed at 0.04 s. Median peak RSS changed from 21,577,728 to
21,315,584 bytes and median instructions retired from 498,119,267 to
497,033,132. The wall samples overlap. [Raw pairs](samples.csv)
