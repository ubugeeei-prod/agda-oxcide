# Lower closed Boolean computations

Start from the checked HIR and build one Cranelift function in memory.
Recognize the checked Boolean datatype and its two nullary constructors
through their declaration identities and shape. Represent false as zero and
true as one. Accept a closed definition, a reference to an earlier closed
definition, or an application of an earlier explicit unary Boolean selector.

The selector may return its input, return a constructor, or split once on
its argument without index refinements. Lower the split to forward branches
and a merge block with one typed parameter. Earlier-declaration references bound alias expansion
and the resulting function has no loops or calls. Stop after 256 expression
visits and cap the command buffer at 8,192 words. The result supports
verified execution and a human-readable dump from the official CLIF writer.

Agda and agx check the Boolean encoding, branch-selection model, command
budget arithmetic, and reference computations. Native tests compare the
results, inspect the generated split and merge, and reject unsupported input
shapes and out-of-budget expressions. The model covers its stated Boolean
representation. Refinement through the OxCaml, Rust, and code generation
boundaries remains open. [Native implementation](../../agda-oxcide/native/README.md)
