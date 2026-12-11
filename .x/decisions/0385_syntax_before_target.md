# Declare a notation before its target

The standard library writes `syntax Plus R x y = x [ R ]⁺ y` before
`data Plus`, whose constructors already use the notation, and declares
`syntax Implies …` before `Implies` in a module with parameters. Agda
scopes `syntax` declarations over their declaration block like fixity
declarations, so the order within the block does not matter.
[Agda 2.8 syntax declarations](https://agda.readthedocs.io/en/v2.8.0/language/syntax-declarations.html)

A `syntax` declaration whose target is not in scope is now kept with the
block as data: the target spelling and the parsed declaration. When the
block declares that name, the notation is built and put in scope at once,
before a datatype's constructors are checked. It is exported with its
target. A keyword block such as `private` or `mutual` shares the pending
declarations of the block around it. A declaration that is still waiting
when its block ends is rejected as before with `not in scope`; pinned Agda
only warns about an unknown name there, so agx stays stricter. A notation
is never active before its target is declared: a use earlier in the block
is still out of scope, as it is in Agda.

The colocated equations in `notations.agda` compute through a datatype
whose constructors use its own notation and through a notation over a
module parameter. Pinned Agda 2.8.0 and agx both check them. At the pinned
revision, the transitive closure and indexed homogeneous relation modules
move from `not in scope` diagnostics to successful checks, eight modules
in all. `Categories.Category.Construction.Path` now stops later, at a
section with a trailing open hole.
