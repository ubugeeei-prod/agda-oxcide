# Infer the face of a local system from its use

The [Agda 2.8.0 equivalence module](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/data/lib/prim/Agda/Builtin/Cubical/Equiv.agda)
defines a local `sys` without a signature in `fiberPath`. Its clauses bind
an interval variable and then give face constraints. A later application
of `hcomp` determines the type of the interval variable. The clauses in
turn determine the face that `hcomp` must check.

Postpone the lambda until its type is available, then run the system
checker in its original lexical scope. Retry pending constructors before
refusing a blocked face. Preserve the partial result family in the generated
`primPOr` so the kernel can infer the type when it verifies the solution.
The normal checks for coverage, agreement and the base still apply.
A module nested inside a local where block gives its private declarations
their own scope, matching Agda's warning behavior.

Embed the pinned source unchanged under the same license as HCompU.
Bind the three equivalence builtins only in that source. The local system
test checks acceptance and a mismatch at one endpoint against Agda 2.8.0.
Both checkers accept `pathToEquiv` at a variable line of types. Inferring
arbitrary systems without an expected type remains open.
