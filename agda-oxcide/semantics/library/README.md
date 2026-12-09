# Builtin modules

Embed the sources of the builtin modules that Agda programs import, so a
distributed agx needs no Agda installation. `Agda.Primitive` is provided by the
kernel itself and is not listed here.

The embedded modules are authored for this repository. They declare the same
public names, fixities, and `BUILTIN` bindings that Agda documents for its
builtin library, because programs depend on that interface. They are checked by
agx like any other module; nothing in them is trusted without checking.

Embedded: `Agda.Builtin.Bool`, `Nat`, `List`, `Maybe`, `Equality`, `Unit`, and
`Sigma`. Strings, characters, floats, words, reflection, coinduction, sizes,
and the cubical primitives are not provided; importing them is an error.

The safe model states arithmetic laws that the kernel's literal fast paths must
agree with. Agreement is checked by the executable kernel cases, not proved.
