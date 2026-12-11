# Mutual recursion

Owned conformance cases for the Agda user manual page
[Mutual recursion](../../../git/agda/doc/user-manual/language/mutual-recursion.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_interleavedmutual_functions` (accept): In an `interleaved mutual` block the clauses of different functions may be mixed, as long as each signature comes first.
- `ex02_interleavedmutual_datatypes` (accept): Data and record declarations can be split into a signature and one or more `data … where` blocks; `data _ where` adds constructors to whichever datatypes their types name.
- `ex03_reject_interleavedmutual_clause_first` (reject): Inside an interleaved mutual block a function's signature must still come before its clauses.
- `ex04_forward_declared_functions` (accept): Placing all signatures before the definitions makes the functions mutually recursive; the block's span is inferred. A later signature may mention an earlier function, and other declarations such as postulates may sit in between.
- `ex05_forward_declared_datatype` (accept): A datatype is declared without `where` and defined later without a type signature.
- `ex06_forward_declared_recordtype` (accept): Records are split the same way: the declaration has the telescope and sort, the definition only names the parameters.
- `ex07_reject_typed_parameters_definition` (reject): The parameters in the definition part behave like left-hand side variables and must not carry type signatures.
- `ex08_definition_hidden_parameters` (accept): In the definition part, implicit parameters can be omitted or bound by name.
- `ex09_universe_forward_declaration` (accept): A universe of type codes and their interpretation need each other: the constructor `pi` mentions `Interpretation`.
- `ex10_reject_second_constructors_block` (reject): Outside an interleaved mutual block, a datatype has only one `data … where` block.
- `ex11_privatedeclaration_abstractdefinition` (accept): For a separated declaration and definition, `private` goes on the declaration and `abstract` on the definition.
- `ex12_oldstyle_mutualblock` (accept): A `mutual` block lets each definition follow its own signature while still referring to the later ones.
- `ex13_oldstyle_mutualblock_universe` (accept): The universe example in a `mutual` block: Agda moves the declarations before the definitions.
- `ex14_reject_submodule_inside_mutualblock` (reject): Module definitions with `module … where` are not supported in old-style mutual blocks.
- `ex15_reject_mutually_non_terminating` (reject): Mutually recursive functions are termination checked together: here neither call decreases its argument.
- `ex16_reject_mutually_negative_occurrence` (reject): Positivity is checked across a mutual block: `Odd` occurs negatively in `Even`, which `Odd` in turn refers to.

## agx status

agx rejects 4 of the 6 rejected cases. It accepts `ex07_reject_typed_parameters_definition` and
`ex14_reject_submodule_inside_mutualblock`, parity gaps reported to the parity-gap lane.
agx refuses 4 of the 10 accepted cases: `ex01_interleavedmutual_functions`, `ex02_interleavedmutual_datatypes`, `ex08_definition_hidden_parameters`, `ex11_privatedeclaration_abstractdefinition`.
