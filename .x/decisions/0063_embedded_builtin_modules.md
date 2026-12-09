# 0063: Embed authored builtin modules

## Decision

Add `agda-oxcide/semantics/library` with embedded sources for
`Agda.Builtin.Bool`, `Nat`, `List`, `Maybe`, `Equality`, `Unit`, and `Sigma`.
agx checks them like user modules. `Agda.Primitive` is supplied by the kernel.

## Rationale

Every colocated specification imports `Agda.Builtin.*`. Upstream Agda reads
those modules from its data directory. A distributed agx must not require an
Agda installation, so the sources ship inside the executable.

The modules are written for this repository against the documented public
interface of the builtin library: names, fixities, and `BUILTIN` bindings.
Programs depend on exactly that interface.

## Evidence

Each embedded module lexes and parses in the library's cases. The new
elaborator checks them whenever a specification imports them.
`library.agda` is checked by upstream Agda 2.8.0 and by the new elaborator.

## Open questions

- Strings, characters, floats, words, reflection, coinduction, sizes, and
  cubical primitives are not provided.
- Interface compatibility with upstream is by construction and by the
  specifications that import these modules, not by an automated comparison.
