# Refuse higher inductive types and unembedded builtin modules

With path types checked (decision 0569), cubical programs reached two
gaps that agx reported as errors, even though the programs are valid:

- **Higher inductive types.** A data declaration with a path constructor,
  such as `loop : base ≡ base`, failed with `not in scope: base`.
  Upstream puts earlier constructors in scope for later ones. When the
  result was a path, it failed with "a constructor must build …".
- **Builtin modules.** Upstream modules that agx does not embed, such as
  `Agda.Builtin.Cubical.Glue`, failed with `module not found`.

## Rule

- Under a cubical mode, if checking a constructor's type fails and that type
  names an earlier constructor of the same declaration, the declaration is
  refused as `unsupported: higher inductive types (path constructors)`.
  The same refusal applies when a constructor's type ends in a path type.
  Other errors in constructor types are reported as before.
- The upstream cubical modules that agx does not embed yet (`Equiv`,
  `Glue` and `HCompU` under `Agda.Builtin.Cubical`) are listed in
  `Elab.unembedded_builtin_modules`. Importing one is
  `unsupported: the builtin module …`. Any other missing module is still
  `module not found`.

## Soundness

Both changes turn errors into refusals and accept nothing new. A
constructor type that names an earlier constructor can also be wrong for
another reason, such as `u : t → T`. Upstream rejects it, and agx now
refuses it. That is a refusal of a wrong program, not an acceptance.

## Evidence

The `elab_test` cases cover path constructors written both ways, the errors
that stay errors with and without `--cubical`, and the import of
`Agda.Builtin.Cubical.Glue`.
