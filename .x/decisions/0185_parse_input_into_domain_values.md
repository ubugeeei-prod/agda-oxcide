# 0185: Parse input into domain values

Prefer Lexi Lambda's [Parse, don't validate](https://lexi-lambda.github.io/blog/2019/11/05/parse-don-t-validate/)
at input boundaries. A successful parse or checked constructor preserves
what it learned in the type it returns, so callers can rely on that
information and each stage can check the invariants it can establish.
Lossless syntax still retains malformed source for diagnostics and tooling.
The executable owns external resources, and parsers turn the acquired data
into domain values.

For hot-path tuning, a measured implementation can use a faster internal
representation. Keep the interface contracts, observable failures, and
resource bounds intact. Compare equivalent behavior on the pinned compiler
and record the evidence in the [benchmark history](../bench/README.md).
