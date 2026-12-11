# Record types

Owned conformance cases for the Agda user manual page
[Record types](../../../git/agda/doc/user-manual/language/record-types.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_pair_projections` (accept): A record declaration defines a type constructor and one projection per field. The record parameters are implicit arguments of the projections.
- `ex02_opened_projections` (accept): Opening the record module brings the projections into scope without the `Pair.` prefix.
- `ex03_recordexpression` (accept): A record expression gives a value for every field.
- `ex04_prefix_copatterns` (accept): A named definition can give each field separately with prefix copatterns.
- `ex05_postfix_copatterns` (accept): Copatterns can also be written postfix, with a dot before the field.
- `ex06_copattern_lambda` (accept): A pattern lambda can define a record with postfix copatterns only.
- `ex07_constructordirective` (accept): The `constructor` directive names a constructor that takes the fields in order.
- `ex08_anonymous_constructorname` (accept): Without a `constructor` directive the generated constructor is still reachable as `Record.constructor`, in expressions, quotes, and pragmas.
- `ex09_reject_abstractrecord_constructorname` (reject): The constructor of an abstract record cannot be used outside the abstract block.
- `ex10_reject_privaterecord_constructorname` (reject): `R.constructor` is only available where the record itself is in scope.
- `ex11_fields_between_declarations` (accept): Fields may come in several blocks with other declarations in between, and later fields may depend on earlier ones.
- `ex12_reject_missing_fieldvalue` (reject): A record expression must give every field.
- `ex13_unknown_fieldname_warning` (accept): A record expression should only mention fields of the record type; an unknown field produces a warning and is dropped.
- `ex14_building_from_modules` (accept): A record expression can take fields from a module's definitions; an explicit field takes precedence over one from a module.
- `ex15_building_from_applied_modules` (accept): The modules may be applied to arguments and carry import directives.
- `ex16_reject_fieldvalue_from_two_modules` (reject): A field provided by more than one module is ambiguous.
- `ex17_prefix_and_postfix_projections` (accept): A projection can be applied like a function or written postfix after a dot.
- `ex18_matching_on_records` (accept): Inductive records can be matched by constructor, by a let binding, or by a record expression used as a pattern.
- `ex19_recordupdate` (accept): `record old { … }` copies `old` and replaces the listed fields. The same update can be written by building from the record module.
- `ex20_update_skips_implicit_fields` (accept): Implicit fields are not copied by an update, so the length is inferred again for the new vector.
- `ex21_reject_update_changing_type` (reject): An update cannot change the type of the record, including its parameters.
- `ex22_recordmodule_opened_on_value` (accept): The record module is parameterised by a record value; opening it on `p` binds `fst` and `snd` to the fields of `p`.
- `ex23_recordmodule_definitions` (accept): Definitions inside a record declaration join the record module.
- `ex24_reject_matching_definition_between_fields` (reject): Only simple definitions without pattern matching may sit between fields, because the constructor type must be expressible with `let`.
- `ex25_eta_equality` (accept): Non-recursive records have η-equality: every value equals the record built from its projections.
- `ex26_reject_no_eta_equality` (reject): `no-eta-equality` disables the η rule, so the same equation no longer holds by `refl`.
- `ex27_finite_depth_tree` (accept): An `inductive` record may mention itself in its fields. It keeps η-equality, so it can be matched on and recursed over.
- `ex28_reject_recursive_without_directive` (reject): A recursive record must be declared `inductive` or `coinductive`.
- `ex29_patterndirective_matching` (accept): An inductive record without η-equality can still be matched on if it carries the `pattern` directive.
- `ex30_reject_matching_without_patterndirective` (reject): Without η-equality and without the `pattern` directive, matching on an inductive record is not allowed.
- `ex31_redundant_patterndirective_warning` (accept): If `eta-equality` is declared explicitly, a `pattern` directive is redundant and Agda only warns about it.
- `ex32_reject_copatterns_on_matchable` (reject): Copattern definitions are not allowed for an inductive record that has matching enabled without η-equality: that would break canonicity or subject reduction.
- `ex33_infinite_stream` (accept): A `coinductive` record allows infinitely deep values, defined by copatterns.
- `ex34_reject_matching_stream` (reject): Coinductive records cannot be matched on.
- `ex35_stream_eta_warning` (accept): η-equality for coinductive records is not allowed, since it could make Agda loop. An `eta-equality` directive is ignored with a warning.
- `ex36_superclass_instancefield` (accept): An instance field models a superclass: an `Ord A` argument also makes its `Eq A` field available to instance search.
- `ex37_reject_conflicting_instancefields` (reject): Two record arguments that both provide `Eq A` give two candidates, so the `Eq A` goal of `_==_` is not resolved.
- `ex38_overlappable_instancefields` (accept): Marking both fields `overlap` lets instance search pick the left-most candidate, here the one from `Ord`.
- `ex39_omitted_instancefield_clauses` (accept): Copattern definitions of instances may omit clauses for instance fields; instance search fills them in.
- `ex40_instancefield_keyword` (accept): `field instance p : P` makes the projection a top-level instance `{{Q}} → P` instead of an instance argument of the constructor.

## agx status

agx rejects 13 of the 12 rejected cases. It accepts `ex28_reject_recursive_without_directive`, a parity gap
reported to the parity-gap lane: agx does not require `inductive` or `coinductive` on a recursive record.
agx refuses 10 of the 28 accepted cases: `ex06_copattern_lambda`, `ex08_anonymous_constructorname`, `ex13_unknown_fieldname_warning`, `ex27_finite_depth_tree`, `ex33_infinite_stream`, `ex35_stream_eta_warning`, `ex36_superclass_instancefield`, `ex38_overlappable_instancefields`, `ex39_omitted_instancefield_clauses`, `ex40_instancefield_keyword`.
