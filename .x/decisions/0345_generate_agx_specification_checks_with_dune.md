# Generate agx specification checks with Dune

Use the root `@@self` alias for agx checks of the colocated Agda
specifications and the owned smoke fixtures. It is part of the Dune build
requested by `./x check` and is also available through `verify self`.

The verification runner emits the specification rule from the implementation
inventory. Dune builds the rule file under `.x/verify/generate` and loads it
with `dynamic_include` in the virtual `verify_specs` directory. The loading
directory sits outside the roots scanned for implementation files, so the
generator can discover new files without loading its own output. The
bootstrap package supplies its own minimal Dune file for its launcher-only
source tree. [Using rule generation][generation]

The positive rules check the declared specifications and examples in Dune
sandboxes. The negative rule requires exit status 1 and compares the compact
diagnostic against a peer snapshot. Its `no-infer` action keeps the captured
diagnostic local to the sandbox so Dune treats the check as an alias action.
A trace of `@@self` showed no agx processes on an unchanged run and three
agx processes when forced, including the negative case.

A scratch workspace verified that adding an implementation added its
colocated specification to the generated rule. A type error in that
specification failed the alias, and correcting its source made it pass.
Changing the expected rejection independently failed the diagnostic diff.

[generation]: https://dune.readthedocs.io/en/stable/howto/rule-generation.html
