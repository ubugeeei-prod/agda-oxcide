# 0104: Generalizable variables are metavariables until the signature is done

## Decision

While a signature is elaborated, a generalizable variable it mentions is a
metavariable over the context the signature stands in, with the variable's
declared type. The variables that this type mentions are made for that
variable alone: `A` and `B` of type `Set a` each have a level, named `A.a`
and `B.a`. When the signature is done, the metavariables that are still
unsolved become hidden arguments, each after those its type mentions and
otherwise in the order they were made; those that an equation of the
signature solved do not. A metavariable that has become an argument is
frozen.

Between a metavariable for a generalizable variable and another one, the
other is solved; between two of them, the younger. A metavariable solved to
one of them is solved, and has that one's type.

Other metavariables that the signature leaves open, such as the level in
`… → Set _`, are replaced by metavariables that take the new arguments as
well, so that the clauses can solve them in terms of those.

The parameters of modules, datatypes, and records are still generalized by
binding the variables before elaboration, as in decision 0082. There a level
that a variable's type mentions is bound for that variable alone, under no
name; other variables that the type mentions are shared across the
telescope.

The type of a generalizable variable is elaborated with no name of the
surrounding context in scope: it means what it meant where the variable was
declared, even inside a module that has a parameter of the same name.

## Rationale

`map′ : (A → B) → (B → A) → Dec A → Dec B` with `A B : Set a` is used in
`Relation.Binary.Consequences` at two universes, which stood before 469
modules of the standard library fixture. Binding one `a` before both made
the two types share a level. Upstream gives each variable its own nested
variables and lets the signature's equations make them equal where they
must be: in `x ≡ y → y ≡ x` with `x y : A` there is one `A`. Which nested
variables coincide is known only after the signature has been elaborated,
so they cannot be bound before it.

Upstream puts the generalized variables in scope of every metavariable
through a placeholder in the context. Here the metavariables that need them
are made anew afterwards, each solved to its successor applied to the
generalization metavariables, so that what was recorded about the old one
still holds of the new.

Freezing is what upstream does as well: an equation that would later solve
such a metavariable would change a type that has been published.

A frozen metavariable is a fixed unknown. As an argument of another
metavariable it is treated as a variable would be, so that an equation left
from the signature, in which the new arguments still appear as the frozen
metavariables, can be solved as a pattern.

## Evidence

Named cases in `generalization_test`: two variables at two universes, with
the arguments given by position in upstream's order and in another; two
variables whose types an equation makes one; a level the signature names
beside the level of a variable's type; the name `a` not reaching the latter;
binders typed by variables; a level left open by a variable's type; and a
variable mentioned twice or not at all. Kernel cases in `unify_test` cover
kept and frozen metavariables. Upstream Agda 2.8.0 agrees on nine sources,
with the same message for the level mismatch.

`generalization.agda` proves that a signature can be had back from its
generalization, that one without generalizable variables is unchanged, and
states the rule on a signature used at two universes.

## Open questions

- Datatype constructors do not generalize: a variable in their types is an
  error. The type of a record field is generalized like a signature, and
  the hidden arguments count towards the field's universe.
- In a telescope, variables other than levels that a parameter's type
  mentions are shared, and the levels are never made equal: a telescope in
  which upstream would unify two of them is rejected.
- A metavariable of the signature that is not applied to distinct variables
  where it occurs is not given the new arguments.
