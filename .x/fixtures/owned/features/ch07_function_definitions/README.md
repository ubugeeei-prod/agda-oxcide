# Function definitions

Owned conformance cases for the Agda user manual page
[Function definitions](../../../git/agda/doc/user-manual/language/function-definitions.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_defining_clauses` (accept): A function is a type signature followed by clauses: the function applied to patterns, `=`, and a right-hand side.
- `ex02_recursive_definition` (accept): A function may call itself recursively on structurally smaller arguments.
- `ex03_top_to_bottom_matching` (accept): Clauses are tried from top to bottom; the first one whose patterns match is used, even when a later clause also matches.
- `ex04_reject_defined_function_match` (reject): Patterns consist only of constructors and variables; a defined function such as `_+_` cannot be matched on.
- `ex05_forced_repeated_binder` (accept): Matching `refl` forces both numbers to be equal, so Agda accepts the same variable name for both of them.
- `ex06_reject_repeated_binder` (reject): A variable may occur more than once on a left-hand side only if all its occurrences are forced to be equal; here they are independent.
- `ex07_reject_missing_clause` (reject): The clauses together must cover every possible input.
- `ex08_reject_non_terminating` (reject): The function must terminate on every input: here the recursive call is on the same argument.
- `ex09_dotpattern` (accept): A dot pattern `.t` records the only value an argument can have once the other patterns are matched. Matching `sq m` forces `n` to be `m * m`.
- `ex10_dotpattern_alternatives` (accept): A dot pattern can always be replaced by `_` or by a fresh variable. A variable then evaluates to the forced value in the body.
- `ex11_reject_wrong_dotpattern` (reject): A dot pattern is checked: it must equal the value forced by the other patterns. `m + m` is not `m * m`.
- `ex12_dotpatterns_shape_case_tree` (accept): Dotting the first argument makes Agda split on the second argument first, so every clause holds definitionally and --exact-split accepts the definition.
- `ex13_absurdpattern` (accept): The absurd pattern `()` marks an argument for which no constructor applies. The clause then has no right-hand side.
- `ex14_absurdpattern_right_hand_side_warning` (accept): A clause with an absurd pattern should omit its right-hand side. Agda ignores a right-hand side given anyway and only warns about it.
- `ex15_reject_absurdpattern_possible` (reject): The absurd pattern is accepted only if unification fails for every constructor. `Even 2` is inhabited by `even-plus2 even-zero`.
- `ex16_aspattern` (accept): `xs@(x ∷ xs₁)` names a list while also matching it, so the whole list can be passed on unchanged.
- `ex17_aspattern_reduces` (accept): An as-pattern name reduces to the value of the pattern it names.
- `ex18_case_tree_definitional_clauses` (accept): Definitions are compiled to case trees. `max` splits on its first argument first, so the first and third clauses hold by `refl`.
- `ex19_reject_non_definitional_clause` (reject): The second clause of `max` does not hold definitionally: for a variable `m`, `max m zero` is stuck on the split of `m`.
- `ex20_exact_split_catchall` (accept): Under --exact-split, a catch-all clause that does not hold definitionally must be marked with the CATCHALL pragma.
- `ex21_reject_exact_split_violation` (reject): Under --exact-split, the unmarked non-definitional clause of `max` is flagged.
- `ex22_no_exact_split_override` (accept): --no-exact-split overrides an earlier --exact-split, so `max` is accepted again.
- `ex23_useless_catchall_warning` (accept): A CATCHALL pragma on a clause that holds definitionally anyway is superfluous and only produces a warning.

## agx status

agx rejects all 8 rejected cases. It refuses 4 of the 15 accepted cases:
`ex14_absurdpattern_right_hand_side_warning`, where Agda only warns,
`ex20_exact_split_catchall`, `ex22_no_exact_split_override`, and
`ex23_useless_catchall_warning`, which use CATCHALL or --exact-split options.
