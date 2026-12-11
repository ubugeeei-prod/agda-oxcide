# Function types

Owned conformance cases for the Agda user manual page
[Function types](../../../git/agda/doc/user-manual/language/function-types.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_non_dependent_arrow` (accept): A non-dependent function type is written `A → B`. The arrow associates to the right, so `Nat → Nat → Nat` takes two numbers.
- `ex02_dependent_arrow` (accept): In `(x : A) → B` the result type B may mention the bound variable x.
- `ex03_application_substitutes` (accept): Applying `f : (x : A) → B` to `a : A` gives a term of type B[x := a]: here `zeros 2 : Vec 2`.
- `ex04_reject_substituted_index_mismatch` (reject): The result type depends on the argument: `zeros 2` has type `Vec 2`, not `Vec 3`.
- `ex05_reject_argument_type_mismatch` (reject): The argument must have the domain type of the function.
- `ex06_reject_applying_non_function` (reject): Only terms of function type can be applied.
- `ex07_omitted_arrows_and_shared_types` (accept): Arrows between consecutive bindings may be omitted, and `(u : V) (v : V)` may be shortened to `(u v : V)`. The three types below are equal.
- `ex08_binder_notation` (accept): Grouped and shared binders are only notation: each pair of types below is definitionally equal.
- `ex09_universal_quantifier_notation` (accept): `forall` (or `∀`) introduces a binder whose type may be omitted, in which case the type is `_` and must be inferred.
- `ex10_reject_unsolved_binder_type` (reject): An omitted binder type must be determined by its uses. Nothing fixes the type of `x` here.
- `ex11_curried_lambda_notation` (accept): A lambda with several binders abbreviates nested lambdas.
- `ex12_application_left_associative` (accept): Application associates to the left: `f a b` means `(f a) b`.
- `ex13_function_type_sort` (accept): A function type lives in the larger sort of its domain and codomain: quantifying over `Set` yields a type in `Set₁`.
- `ex14_reject_function_type_too_large` (reject): Quantifying over `Set` cannot produce a type in `Set`.

## agx status

agx agrees with Agda on all 14 cases (9 accepted, 5 rejected).
