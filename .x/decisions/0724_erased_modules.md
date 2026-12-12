# Enter compile-time mode for erased module declarations

Keep a nested module's quantity on its declaration, including a module
application with its own telescope. Check parameters, arguments and
members in the existing compile-time mode. Applying or aliasing a
module in this mode erases the copies and preserves the original scope.

Inferred definitions and datatype headers need the same erasure as
explicit signatures. Mark record constructors and projections as well.
Check record expressions and updates where the constructor is chosen,
since they can build the value without naming the constructor.

Agda 2.8.0 and agx agreed on ten probes covering anonymous and named
modules, inferred values, aliases with and without parameters,
datatype names, constructors, record literals and projections. Chapter
35 now accepts the example with both a module and an application.
The file's own module header is outside this change.
[Measurements](../bench/history/2026_12_12_rewrite_proofs_and_imports/README.md#erased-modules)
