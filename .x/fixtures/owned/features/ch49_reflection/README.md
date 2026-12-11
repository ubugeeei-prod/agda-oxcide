# Reflection

Cases for the Agda user manual page `language/reflection`: name
literals, reflected terms, macros, `unquote`, tactic arguments,
unquoted declarations, the `TC` monad, and the system-call and `--safe`
restrictions. All cases use the builtin bindings in
`Agda.Builtin.Reflection`.

| Case | Expect | Shows |
| --- | --- | --- |
| `ex01_name_literals` | accept | `quote` in terms and patterns, name equality and printing |
| `ex02_name_out_of_scope` | reject | A quoted name must be in scope |
| `ex03_name_fixity` | accept | `primQNameFixity` |
| `ex04_quoted_terms` | accept | `quoteTerm` and the shape of reflected terms |
| `ex05_plus_to_times` | accept | A macro that rewrites its quoted argument |
| `ex06_goal_directed_solver` | accept | A macro that inspects its goal with `inferType` |
| `ex07_metaprogram_reports_error` | reject | `typeError` with embedded names |
| `ex08_run_metaprogram` | accept | `unquote` runs a metaprogram on a hole |
| `ex09_ill_typed_solution` | reject | `unify` checks the solution's type |
| `ex10_default_arguments` | accept | `@(tactic …)` on arguments and record fields |
| `ex11_define_declared` | accept | `unquoteDef` with `defineFun` |
| `ex12_declare_and_define` | accept | `unquoteDecl` with `declareDef` |
| `ex13_generated_datatype` | accept | `unquoteDecl data` with `declareData` and `defineData` |
| `ex14_define_undeclared` | reject | `unquoteDef` needs an existing signature |
| `ex15_inspect_definitions` | accept | `getDefinition` and `normalise` |
| `ex16_catch_failures` | accept | `catchTC` backtracks |
| `ex17_recursive_metaprogram` | reject | Macros cannot be recursive |
| `ex18_exec_needs_flag` | reject | `execTC` needs `--allow-exec` |
| `ex19_axiom_under_safe` | reject | `declarePostulate` fails under `--safe` |
| `ex20_value_term_roundtrip` | accept | `quoteTC` and `unquoteTC` |

Not covered: declaring the reflection builtins by hand, as the manual's
listings do, because they would clash with `Agda.Builtin.Reflection`.
Not covered: a successful `execTC` call, which needs a trusted
executables file outside the repository.

## agx status

Checked at the commit that added this chapter. agx refuses all 20 cases.
Most stop at "module not found: Agda.Builtin.Reflection". ex10 stops at
"unsupported syntax: expected @0 or @erased". ex13 stops at "unsupported
syntax: unquoteDecl data". None of the 8 rejected cases is accepted.
