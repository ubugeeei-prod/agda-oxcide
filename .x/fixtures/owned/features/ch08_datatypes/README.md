# Data types

Owned conformance cases for the Agda user manual page
[Data types](../../../git/agda/doc/user-manual/language/data-types.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_natural_numbers` (accept): A simple datatype lists its constructors; each constructor's type ends in the datatype being defined.
- `ex02_booleans_and_unit` (accept): Truth values have two constructors; the trivially true proposition has exactly one.
- `ex03_empty_type` (accept): A datatype with no constructors has no elements; matching on it with an absurd pattern proves anything.
- `ex04_binary_trees` (accept): Constructors may take several recursive arguments: non-empty binary trees with numbers in the leaves.
- `ex05_brouwer_ordinals` (accept): A constructor may take a function returning the datatype: the limit of a sequence of Brouwer ordinals.
- `ex06_reject_foreign_target_type` (reject): A constructor's type must end in the datatype being defined.
- `ex07_reject_duplicate_constructors` (reject): Constructor names must be new with respect to the current signature.
- `ex08_parameterised_list` (accept): Parameters are declared before the colon and are the same for every constructor.
- `ex09_reject_parameter_varies` (reject): A parameter cannot vary between constructors: `numbers` targets `List Nat` instead of `List A`.
- `ex10_indexed_vector` (accept): Indices are declared after the colon and may differ between constructors; the index `n` is bound in the constructor itself.
- `ex11_indexed_predicate` (accept): An indexed datatype can describe a predicate: `Even n` holds exactly for even `n`.
- `ex12_general_form_universe_level` (accept): The general form allows parameters, indices, and a universe level for the datatype's sort.
- `ex13_reject_argument_too_large` (reject): The constructor arguments must fit in the datatype's sort: a `Set` argument needs a datatype in `Set₁`.
- `ex14_reject_index_as_parameter` (reject): A value declared before the colon is a parameter; constructors cannot target a different value for it.
- `ex15_strictly_positive_nesting` (accept): The datatype may occur as the result of a function argument or as the parameter of another strictly positive datatype.
- `ex16_reject_negative_occurrence` (reject): `Bad` occurs to the left of an arrow in a constructor argument, which is a negative position.
- `ex17_reject_positive_but_not_strict` (reject): An occurrence to the left of two arrows is positive but not strictly positive, and is rejected as well.
- `ex18_no_positivity_check_paradox` (accept): With the positivity check turned off, a negative datatype yields an element of the empty type without any recursion.

## agx status

agx rejects all 7 rejected cases. It refuses 1 of the 11 accepted cases:
`ex18_no_positivity_check_paradox`, which uses --no-positivity-check.
