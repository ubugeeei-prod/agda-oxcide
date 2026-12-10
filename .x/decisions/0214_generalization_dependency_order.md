# 0214 Order generalization dependencies with one traversal

The ordering pass quoted a variable's type for every possible dependency.
When some variables had to wait, it partitioned the remaining list again
after placing each variable. A signature with many unrelated levels and
types repeatedly visited the same terms.

Quote each variable's type once in this pass and collect its references
to generalized metavariables. Creation order needs no sorting if each
dependency has an earlier position. If unification moves a dependency
later, use a fixed-capacity heap of ready positions to keep agx's current
ordering. The heap borrows its array locally and its operations pass
the compiler's zero-allocation check. Terms and graph work are charged
to the kernel step budget.

The colocated Agda example makes a variable depend on a later one. Both
checkers accept the same explicitly supplied arguments in that case.
Agda can place an independent variable differently when a later
dependency has to move. That compatibility case remains open.

[Scaling measurements](../bench/history/2026_12_11_generalization_dependency_order/README.md)
