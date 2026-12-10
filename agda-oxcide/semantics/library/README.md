# Builtin modules

Embed the sources of the builtin modules that Agda programs import, so a
distributed agx needs no Agda installation. `Agda.Primitive` is provided by the
kernel itself and is not listed here.

The sources declare the public names, fixities, and `BUILTIN` bindings of
Agda’s builtin library. agx checks them through its module pipeline.

Embedded: `Agda.Builtin.Bool`, `Nat`, `List`, `Maybe`, `Equality`, `Unit`,
`Sigma`, and `Strict`. The strict operations are kernel primitives with
checked dependent signatures. Strings, characters, floats, words, reflection,
coinduction, sizes, and the cubical primitives are not provided.

The safe model states arithmetic laws that the kernel's literal fast paths must
agree with. Agreement is checked by the executable kernel cases, not proved.
