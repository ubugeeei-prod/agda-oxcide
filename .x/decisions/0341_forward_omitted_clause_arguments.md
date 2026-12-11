# Forward arguments omitted from a clause

Agda clauses can bind different lengths of the same function telescope.
`Data.Nat.Show.readMaybe` names a string literal in its first clause and
returns a function of that string in its second. Requiring every clause to
bind the string prevented checking those definitions.

When the case tree introduces an explicit argument beyond the end of a row,
retain the first omitted slot and the row's type at that point. At the leaf,
check the right-hand side against that function type after refining the
earlier slots. The leaf applies the checked result to the omitted arguments
already bound by the case tree, in telescope order. `where`, `with`, and
`rewrite` see the shorter clause's result type and exposed arguments.

Rows that consume each introduced argument keep their ordinary checking path.
The compiler still checks pattern visibility, arity, coverage, and the result
of every selected clause. The new state is allocated only when an explicit
argument is introduced beyond a row's written patterns.

`clauses.agda` checks order-sensitive and dependent reductions through a
shorter clause. The native cases also cover hidden arguments, local and
abstraction helpers, and rejection of an ill-typed shorter clause. Pinned
`Data.Nat.Show` and `Data.Fin.Show` have executable acceptance cases.
