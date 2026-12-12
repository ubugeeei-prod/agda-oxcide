# Separate ahead-of-time compilation from just-in-time scalar execution

Split at the checked HIR entry. The CLI checks the complete module before
calling either backend. Both instantiate the same bounded traversal of checked
definitions, constructor representations and case trees. This keeps source
refusals, traversal order, intermediate natural bounds and step accounting
identical. In particular an unselected branch can still exhaust the budget.

The object backend emits Cranelift instructions. The JIT folds pure, closed
operations and selectors to an exact scalar, then emits its own constant-return
function. Every argument is known for the currently admitted entry points. The
instruction-set-specific code is confined to encoding the return. Each call
owns its executable mapping and releases it before publication. The JIT and its
tests can be built independently of Cargo. The reference for separating
runtime specialization from kernel equality was *Demand-driven checking and
JIT language specification v0.1*, sections 4, 13 and 14.

At the specification level the two modeled executions agree for admitted
bounded naturals and closed Boolean programs with a defined evaluator result.
At the implementation level the test suite links AOT functions in batches and
compares all 10,080 Nat and 3,250 Bool results with JIT execution and checked
Agda witnesses. CLI tests cover diagnostics, budgets and publication. The
machine encoders, FFI and executable memory mechanism remain in the execution
trust boundary. Open arguments and residual control flow require a future
extension of scalar admission and its equivalence tests.

[Semantic model](../../agda-oxcide/aot/lower.agda) ·
[Execution comparison](../../agda-oxcide/aot/lower_test.ml) ·
[Measurements](../bench/history/2026_12_12_scalar_jit/README.md)
