# Path types

[Decision 0568](0568_partial_elements_and_systems.md) bound `PathP` but
refused path lambdas and path application. This step checks them, following
pinned Agda 2.8.0.

## Rule

- **Path application.** For `p : PathP A x y`, applying `p` to an explicit
  argument `r : I` elaborates to a hidden primitive `PathP.apply`. Its
  arguments are `ℓ A x y p r`, and its type is
  `{ℓ} {A : I → Set ℓ} {x : A i0} {y : A i1} → PathP A x y → (r : I) → A r`.
  agx creates it when `PATHP` is bound, and it is never in scope. It is
  upstream's `IApply` elimination, which keeps the endpoints:
  - At `i0` it is `x`, and at `i1` it is `y`, whatever `p` is. That holds
    even when `p` is a variable or a stuck application.
  - A path lambda is applied.
  - A function that waits for its interval argument is applied: such a
    function is defined by clauses with interval patterns.
  - Otherwise it is neutral. It waits for a metavariable in `p` or `r`,
    so forcing runs it again once that is solved.

  Printing writes it as the application `p r`.
- **Path lambdas.** `λ i → t` against `PathP A x y` binds `i : I` and checks
  `t : A i`. Then `t[i0/i]` must equal `x` and `t[i1/i]` must equal `y`.
  Conversion may solve metavariables here, as upstream's boundary check
  does. A typed binder `λ (i : I) → t` makes a function, not a path, so it
  is rejected, as upstream rejects ch45 `ex05`. A hidden, irrelevant,
  named or pattern binder is rejected as well.
- **Interval clauses.** A clause pattern beyond the arguments of a path type
  binds an interval variable, as in `cong f p i = f (p i)`. Every clause
  that reaches that point must bind it; otherwise agx refuses the
  definition. Each clause body is checked against the path's endpoints
  where the variable is `i0` and `i1`, applied to the arguments that later
  patterns bind. A clause that binds an interval variable cannot use
  `with`, `rewrite`, or a clause function; these are refused.
- **Eta.** Conversion is untyped, so eta for paths comes from function
  eta. A path lambda compared with another value applies that value to a
  fresh variable. A neutral path application compared with anything other
  than a path application is compared as the ordinary application `p r`.
  That fresh `r` is never an endpoint, because otherwise the path
  application would have reduced.
- **Kernel.** The kernel checker accepts a lambda at a path type by
  checking its body at `A i` and its two endpoints.
- **`_≡_`.** `Agda.Builtin.Cubical.Path` defines `x ≡ y` as
  `PathP (λ i → A) x y`. It reduces to the path type, so it needs no rule of
  its own.

## Soundness

- Path application reduces at an endpoint to the endpoint that the path's
  type requires. Every path lambda and interval clause is checked to have
  those endpoints, and so is every path that is constructed. So the
  reduction agrees with applying the path.
- Two path applications are equal when their paths and points are equal.
  Their endpoint and type arguments are also compared, which is stricter
  than upstream (`compareElims` for `IApply` compares the point only).
- Comparing a neutral `p @ r` with `q r` as `p r` against `q r` is
  upstream's path eta. It applies only where `r` is not an endpoint.
- Matching on an interval variable is not possible: `I` is not a datatype,
  and an interval clause pattern only binds a variable.

## Evidence

- Record [0534](0534_face_systems.md) (`PathEndpoints.commute`, commit
  `ca26d035`) proves, in a model without types or lines, that reducing a
  path application at an endpoint and substituting commute when every
  path meets its endpoints. `Unchecked` shows they differ without the
  boundary check. This is a specification proof, not refinement.
- New `elab_test` cases cover:
  - reflexivity, symmetry and `cong` written as a path lambda, as path
    application, and as an interval clause;
  - endpoint reduction of neutral paths;
  - the definitional laws `sym (sym p) = p` and `cong id p = p`;
  - path eta, and function extensionality by interval clauses;
  - a square with two interval clauses, and a connection `p (i ∧ j)`;
  - the endpoint errors of lambdas and clauses, typed and hidden binders,
    clauses that do not bind the interval variable, and `with`;
  - distinct endpoints staying distinct.

## Next

1. `Agda.Builtin.Cubical.Sub`: `Sub`, `inS` and `primSubOut`. Every Cubical
   module now stops there.
2. Compare partial elements face by face, as upstream's
   `compareTermOnFace` does.
3. `transp` with its side condition, then `hcomp` by type former.
