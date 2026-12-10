# 0194: Keep argument checking scratch local

Allocation profiling of the cached-syntax typing workload identified the
application checker and its operand preparation among the recurring sites.
The [comparison](../bench/history/2026_12_11_local_operands/README.md) measures
the typing stage and the native checking and LSP entrypoints.

The application planner records operands in reverse order. Preparing the
operands builds a forward chain in the caller's local region
(`exclave_`, `stack_`, and `[@zero_alloc strict]`). It holds a delay flag and
a nullable checked term per operand. Checked terms may survive as components
of the resulting application. The scratch chain is borrowed by the three
passes that classify delays, check eager operands, and finish checking while
building the application.

An isolated build with `Bytes.create` inserted in `prepare_operands`
was rejected by the strict allocation check.

Classification visits operands in source order before any eager check.
When result comparison goes between the eager and delayed checks, the
local chain remains live across that comparison. The final application uses
source order, including when delayed arguments surround eager ones. The
colocated test checks the resulting value with a proof by reflexivity.

A prototype also moved the reversed planner state into the local region.
It reduced typing heap allocation further, while peak RSS on the editor
stream increased from 19.7 to 21.3 MiB. The retained change scopes only
argument-checking scratch.

[OxCaml stack allocation](https://oxcaml.org/documentation/stack-allocation/intro/) ·
[OxCaml zero-allocation checker](https://oxcaml.org/documentation/miscellaneous-extensions/zero_alloc_check/)
