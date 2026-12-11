# Check the alternative equations of natural arithmetic builtins

The elaborator checked only one recursive presentation for `NATPLUS` and
`NATTIMES`. It also required `NATMINUS` to reduce to its first argument
before inspecting that argument. Pinned Agda accepts more presentations.
[Agda's builtin verifier](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/TypeChecking/Rules/Builtin.hs#L470)

Check addition's base and recursive equations as a pair for either
argument. Check multiplication the same way, allowing either order of its two
summands. For subtraction, when the open right-zero equation does not reduce,
check the zero and successor forms of its left argument separately. The
other subtraction equations still apply. These comparisons use conversion on
open terms after the type check and before installing the builtin's
closed-literal evaluation. Each branch covers the constructors of the
selected recursion argument and compares the recursive step to the same
function on its predecessor.

The native tests exercise arithmetic on literals after binding alternate
definitions and reject wrong recursive steps and base cases. The Agda 2.8.0
comparison covers both addition presentations combined with all four
multiplication presentations, both orders of subtraction patterns, and
four invalid definitions. It also confirms the upstream `Parity.agda`
acceptance and the `TerminationIssue` in `Issue503.agda`. The latter is in
the upstream rejection suite because the file uses a multiplication
presentation that previously stopped agx before termination checking.

The Built-ins chapter now accepts `ex12_nat_functions`, including the
large multiplication and division equalities. The neighboring
`ex13_reject_wrong_natplus` still fails at its builtin binding.
