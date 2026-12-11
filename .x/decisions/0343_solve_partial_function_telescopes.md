# 0343 Solve partial function telescopes during conversion

Compare the domains, codomains, and applications of checked partial
functions with the conversion mode of the caller. In solving mode, the
telescope comparisons can leave ordinary equations that the applications
later determine. In checking mode, conversion still requires equality
without assigning metavariables.

The cartesian-product lemma compares different functions that compute the
same predicate on an eta record. Their codomain universes are joins of
two levels. Applying both predicates to the fresh pair exposes the two
product parameters and determines the levels independently. The initial
join equation must still pass the normal retry before the declaration
can succeed.

The safe Agda example checks the inferred predicates and universes under
two distinct checked functions. Both checkers reject a changed Boolean
index. The native test exercises provisional universe assignments and
their rollback on a failed or read-only trial. Distinct nominal type
heads retain a definite mismatch.

The pinned `Data.List.Membership.Setoid.Properties` now checks all 451
definitions, including `∈-cartesianProduct⁻` at 333:31.

[Agda 2.8.0 function eta equality](https://agda.readthedocs.io/en/v2.8.0/language/lambda-abstraction.html#eta-equality) ·
[Agda 2.8.0 record eta expansion](https://agda.readthedocs.io/en/v2.8.0/language/record-types.html#eta-expansion)
