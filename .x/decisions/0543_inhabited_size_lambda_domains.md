# Check that bounded size lambda domains are inhabited

`Issue1523c.agda` and `Issue1523d.agda` require
`EmptyTypeOfSizes` from Agda 2.8.0. The former uses a typed binder and
the latter gets its domain from an expected type. In both cases the
error is at the lambda. Ordinary clauses and extended lambdas continue
to use the corresponding Agda clause rules.

A lambda domain `Size< u` is inhabited when `u` reduces to infinity or
a successor. For a variable bound, scan the surrounding variables from
newest to oldest. Each `j : Size< (↑^n i)` propagates the lower bound
`i ≥ j + 1 - n`. Stop once the minimum value of the requested bound
is positive. In particular, two strict inequalities can cancel two
successor offsets without proving that a variable is positive.

Retry a blocked domain check after solving constraints. Preserve its
context and source location while a later operand or declaration
determines the missing type or bound. A generalized metavariable is
rigid and cannot delay the check indefinitely.

The accepted `Issue1523d.agda` fixture verifies transitive positive
bounds. The two added rejected fixtures verify the corresponding
failure, including the successor offset that makes the minimum zero.
The local tests cover delayed inference, an ordinary result after a
forward declaration, and the different paths for written lambdas,
inserted implicit binders, and extended lambdas.

[Lambda workload measurements](../bench/history/2026_12_12_size_lambda_domains/README.md)
