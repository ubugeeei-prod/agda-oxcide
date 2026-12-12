# Pattern lambdas following omitted instances

Compare `dd052f76` with [decision 0784](../../../decisions/0784_instance_pattern_arguments.md)
on Darwin arm64 with OxCaml 5.4.0+ox and the Dune development profile.
Import the builtin naturals renaming Nat to ℕ, booleans and equality.
Repeat the final four lines with suffixes 0 through 95, supplying
`Option` explicitly so both builds can check the same source.

```agda
data Option (A : Set) : Set where
  none : Option A
  some : A → Option A
record Walk (T : Set → Set) : Set₁ where
  field run : {A : Set} → (A → ℕ) → T A → ℕ
record Class (T : Set → Set) : Set where
  field value : ℕ
instance
  c : Class Option
  c = record { value = 0 }
build : {T : Set → Set} → ⦃ Class T ⦄ → ({A : Set} → (A → ℕ) → T A → ℕ) → Walk T
build walk = record { run = walk }
example0 : Walk Option
example0 = build {Option} λ where
  f none → 0
  f (some x) → f x
```

Agda 2.8.0 accepted the source. Every fresh `agx check --jobs 1`
process received 16 copies of the same path and reported 203
definitions per copy. Alternate the build order, discard a warm-up
pair and measure nine pairs with `/usr/bin/time -lp`.

Median wall and user times stayed at 0.07 and 0.05 s. Median peak RSS
changed from 21,479,424 to 21,364,736 bytes and instructions retired
from 629,392,728 to 629,073,123. [Raw pairs](samples.csv)
