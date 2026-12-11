# Core language

Owned conformance cases for the Agda user manual page
[Core language](../../../git/agda/doc/user-manual/language/core-language.lagda.rst).
Each case states its expected Agda 2.8.0 outcome in its header.

- `ex01_declaration_kinds` (accept): A program is a sequence of declarations. Each one introduces a name with a type and a definition: a data type, a record, and a function.
- `ex02_modules_and_postulates` (accept): Modules and postulates are declarations too. A module groups declarations under a qualified name; a postulate declares a name with a type but no definition.
- `ex03_local_definitions` (accept): Local definitions are introduced by `let` expressions and `where` blocks.
- `ex04_variables_and_synonyms` (accept): `variable` declares generalisable names; `pattern` declares a pattern synonym usable both as a pattern and as an expression.
- `ex05_fixity_and_pragmas` (accept): Fixity declarations set the precedence of an operator; pragmas such as BUILTIN attach extra meaning to a declaration.
- `ex06_program_options` (accept): An OPTIONS pragma at the top of a file sets program options for it.
- `ex07_signature_apart_from_definition` (accept): The signature part and the definition part of a declaration may be separated by other declarations.
- `ex08_forward_declarations` (accept): Declaring both signatures first lets the two definitions refer to each other: this is how mutual recursion is written.
- `ex09_reject_use_before_declaration` (reject): Names must be declared before they are used: `early` mentions `late` before `late` has a signature.
- `ex10_reject_missing_definition` (reject): A signature must be completed by a definition in the same block.
- `ex11_grammar_terms` (accept): One example of each term former in the core grammar: variables, lambdas, defined functions, function spaces, data types, constructor applications, and sorts.
- `ex12_sort_hierarchy` (accept): Sorts form a hierarchy Set₀ : Set₁ : Set₂ … ; Setω sits above every finite level.
- `ex13_reject_set_inside_set` (reject): `Set` is not a member of itself: it lives in `Set₁`.
- `ex14_reject_lexer_error` (reject): The lexer rejects a block comment that is never closed.
- `ex15_reject_parse_error` (reject): The parser rejects a type signature with no type after the colon.
- `ex16_reject_duplicate_definition` (reject): The nicifier assembles each definition from its parts and rejects a name that is declared twice.
- `ex17_empty_instances_warning` (accept): The nicifier only warns about possibly unintended but valid declarations such as an empty `instance` block.
- `ex18_reject_type_mismatch` (reject): Type checking produces internal syntax only for well-typed terms.
- `ex19_reject_non_terminating` (reject): The safety checks include termination checking: `loop` calls itself on an argument that does not get smaller.
- `ex20_reject_incomplete_match` (reject): The safety checks include coverage checking: the `zero` case is missing.
- `ex21_reject_not_strictly_positive` (reject): The safety checks include positivity checking for data types.
- `ex22_overloaded_constructors` (accept): Two data types may share a constructor name. The expected type decides which constructor is meant.
- `ex23_reject_ambiguous_overload` (reject): Without an expected type an overloaded constructor cannot be resolved.
- `ex24_type_directed_instances` (accept): Instance resolution is type-directed: the instance argument of `default` is found from its type.

## agx status

agx agrees with Agda on all 24 cases (13 accepted, 11 rejected).
