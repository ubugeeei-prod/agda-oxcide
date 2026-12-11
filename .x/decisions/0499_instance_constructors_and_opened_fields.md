# Instance constructors and modules opened with {{...}}

agx read the `instance` block around a constructor and dropped it, so
`refl` from `Agda.Builtin.Equality`, which is declared

```agda
data _≡_ {a} {A : Set a} (x : A) : A → Set a where
  instance refl : x ≡ x
```

never solved an instance goal `x ≡ x`. Pinned Agda 2.8.0 uses such
constructors as candidates. agda2hs relies on it for `case_of_`
(`@0 {{ a' ≡ a'' }}`), `IsTrue`, `All`, and `NonEmpty`.

A datatype now registers each constructor of an instance block once the
datatype is defined, with the same restrictions as instance definitions:
after the datatype's parameters, the candidate may take only ordinary
hidden arguments. A constructor whose fields include explicit, irrelevant,
or instance arguments, such as agda2hs's `allCons`, is refused as an
unsupported candidate rather than ignored. Resolution gives the
parameters metavariables that the goal solves, without applying the
constructor term to them, since constructor terms omit their datatype's
parameters. A constructor is visible when its name stands for it in
scope.

The owned fixture `candidate_constructors.agda` checks with both Agda and
agx; `rejected/instances/missing_candidate.agda` and
`rejected/instances/plain_candidate.agda` are rejected by both with
`InstanceNoCandidate`.

## Opening a module with `{{...}}`

`open R {{...}}` failed with "unexpected hidden argument". Upstream's
`RecordModuleInstance` (`checkSectionApplication'` in
`Agda/TypeChecking/Rules/Decl.hs`) copies the module with its parameter
telescope unchanged, except that the last parameter, the record value for
a record module, becomes an instance argument. agx now copies each
definition that takes the module's parameters with that one binder made
`Instance`; the copy's body is the original definition, since visibility
does not change application. Definitions that take a different number of
parameters are refused, as in ordinary module application.

`owned/opened_fields.agda` checks with both; agx and Agda reject
`rejected/instances/missing_opened_value.agda` for want of an `Eq Nat`
instance.

The instance copies also record their projection origin, like copies that
lack only the record value, so `.f` copatterns can still use them.
