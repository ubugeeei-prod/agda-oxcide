# Termination through constructor applications and let bindings

The coverage lane found two definitions that pinned Agda 2.8.0 accepts and
agx rejected with "a recursive call does not decrease any argument".

## A constructor application in a call

```agda
f (suc n) with n , n
... | a , b = f a
```

`f` calls its with-function with `n , n` for the pattern `suc n`. agx
related a constructor application to a pattern only through the same
constructor, so the call had no order. Upstream's `compareTerm'`
(`Agda.Termination.TermCheck`) takes the infimum of the orders of the
fields and increases it by one: a constructor is one step above its
fields. With `n < suc n` in both fields, `n , n ≤ suc n`. The with-function
then calls `f a` with `a < a , b`, and the composed call decreases.

`Termination.compare_depth` now does the same when no other rule relates
the argument. Each field's depth is capped at one, as Agda's default
cutoff does, the minimum is taken, and one is subtracted. An unrelated
field leaves the application unrelated. agx increases by one for record
constructors too, where upstream may not, so it never accepts more. Agda 2.8.0 rejects `suc n , n` and `n , zero` there, and so
does agx.

## A let binding

```agda
g (suc n) = let m = n in h m
  where
  h : ℕ → ℕ
  h k = g k
```

agx lifts a let definition to a private function over the context, so the
call was `h (m n)`, and `m n` had no order. Upstream substitutes a let
binding into its body, so its termination checker sees `h n`. A lifted
let definition without patterns is now looked through like an `INLINE`
function. Call arguments are compared through such functions too. The
definition stays readable while its own mutual group is checked, which
is the group of the function whose clause declared it. A new
`Session.let_values` table records these definitions. A let definition
that matches on patterns stays a call, as before.

Evidence: `termination` tests cover both programs and their rejected
variants. Feature cases `ch26_termination_checking/ex25` to `ex28` pin
two accepted and two rejected programs. `./x oracle --features ch26`
matched pinned Agda 2.8.0 on all 28 cases of the chapter. The stdlib
sweep is unchanged.
