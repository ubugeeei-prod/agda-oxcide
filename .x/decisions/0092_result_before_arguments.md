# 0092: The result of an application is compared before its arguments

## Decision

When an application is checked against a type, the arguments that the rest of
the function type does not depend on are set aside, the result type is
compared with the expected type, and those arguments are checked afterwards
in order. An argument that the rest of the type depends on ends this: what
was set aside is checked, and the application goes on argument by argument
as before.

"Depends on" is decided on the codomain as a term first. When the argument
occurs only among the arguments of metavariables, the value of the codomain
decides, because such an occurrence is gone once the metavariable is solved.

## Rationale

`⊥-reflects = of λ ()` in `Relation.Nullary.Reflects`, with
`of : ∀ {b} → if b then A else ¬ A → Reflects A b`, stood before 223 modules
of the standard library fixture. The type of the argument is stuck on `b`,
which only the result determines. Upstream compares the target type first
when it does not depend on the visible arguments; this is that rule.

The level of a datatype in the result is a metavariable applied to every
variable in scope, the argument's own binder among them. Read as a term the
result then depends on the argument, and with only that test the rule would
never apply to a level-polymorphic datatype.

## Evidence

A named case in `heads_test`: the application above for an absurd function,
a value, and a function; a mismatch in the argument and one in the result;
and a function whose result depends on an argument. A named case in
`term_test` covers the test for occurrences outside metavariables. Upstream
Agda 2.8.0 agrees on the sources.

`heads.agda` states what the rule relies on: a result that does not depend on
an argument is the same for a placeholder as for the argument.

## Open questions

- Upstream also postpones checking an argument whose type is blocked. That
  is not implemented; a dependent application whose argument type is known
  only later is still rejected here.

## Correction

The result is compared first only when it is rigid: not a metavariable and
not a function type. `proj₁ p` for a pair of polymorphic functions has the
metavariable `A` as its result; compared first, `A` was fixed to the type
asked for, with the hidden arguments already applied, and then did not fit
the pair. Upstream has the same condition. `Relation.Binary.Structures`
needs it, and a named case in `heads_test` covers it.

## Addition

Among the arguments that were set aside, a function written out whose
argument type is still a metavariable is checked after the others. In
`map₂ (λ v → v refl) p` the type of `v` comes from the pair `p`; checked
first, `v refl` made it a plain function type, and the pair's component,
which takes a hidden argument first, no longer fitted. This is a small part
of what upstream does by postponing any problem whose type is blocked.
`Function.Structures` needs it, and a named case in `heads_test` covers it.

