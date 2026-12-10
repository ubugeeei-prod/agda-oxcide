# Read checked HIR as declarations

The HIR v2 human-readable dump puts the declaration form, symbol, and type on
one line. Braced function bodies expose binding, splitting, and returning in
stored order.
Case alternatives have a distinct `|` prefix. Brackets attach metadata to
the declaration or operation it describes.

The `@` and `%` prefixes follow the distinction between global and local
identifiers in LLVM. In HIR `%0` is a de Bruijn index and `$0` is a case slot. The
declaration layout draws on Cranelift's typed function listings and MLIR's
braced regions. HIR adds constructor and metavariable prefixes and expresses
dependent binders with visibility delimiters and arrows. [LLVM identifiers](https://llvm.org/docs/LangRef.html#identifiers) ·
[Cranelift IR reference](https://github.com/bytecodealliance/wasmtime/blob/main/cranelift/docs/ir.md#overall-structure) ·
[MLIR regions](https://mlir.llvm.org/docs/LangRef/#regions)

Printing follows the precedence of application and dependent arrows. The
notation keeps declared binder names, constructor ordinals, split slots,
source metadata, and meta solutions. The snapshot and focused native cases
review the concrete syntax. The colocated Agda model accounts for ordered
emission and output budgets. [HIR dump syntax](../../agda-oxcide/semantics/dump/README.md)
