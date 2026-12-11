# Lower nested Boolean selectors within the existing budget

Selector results can use the receiver at slot zero, Boolean constructors,
and calls to earlier explicit unary Boolean selectors. Each call checks its
ordering against the declaration whose expression contains it. Closed
entries retain access to earlier closed Boolean definitions.

Both emitted branches spend from one expression budget. Inlining builds the
outer merge after lowering each branch so that a branch ending in a nested
merge still has a forward edge. The 256-visit limit and 8,192-word command
limit cover the full expanded function.

The colocated model proves that nested selector calls preserve the Boolean
encoding. The native tests compare both nested results with checked Agda
witnesses through JIT and independently linked host objects. They inspect
the nested merges in CLIF and exercise the visit limit in an unselected
branch, a forward call, and a global reference in a selector body.
