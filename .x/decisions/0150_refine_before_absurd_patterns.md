# Let a later pattern justify an absurd one

When a constructor still appears to apply to an absurd pattern, try the
other constrained variables before reporting that the type is inhabited.
If the clause also has patterns on arguments that have yet to be introduced,
bind another argument and retry. The later split may refine the indices or
parameters of the earlier argument.

Reuse the existing emptiness check. A record field justifies excluding
its constructor only with eta equality and an empty field in the refined
telescope. Keep the existing refusals for no-eta and coinductive records.
Reject a supplied right-hand side and report auxiliary declarations in an
absurd clause as unsupported before a successful empty split can discard them.

The colocated Agda examples put the absurd pattern on either side of the
equality. Both checkers accept them. The pinned `Data.Nat.Base` moves from
the absurd pattern in `nonTrivial⇒≢1` at 169:17 to incomplete matching
in `s<″s⁻¹` at 380:1, where the imported constructor names need further work.
