# ch36: Modalities

Owned conformance cases for the Agda user manual page
[modalities](../../../git/agda/doc/user-manual/language/modalities.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 6 accept cases, agx accepts 0; of 5 reject cases, agx rejects 5.

- `ex01_annotation_spellings`: accept; agx rejects (not yet supported). Modalities annotate function domains: `@irr`/`@irrelevant`, `@shirr`/ `@shape-irrelevant`, `@relevant`, `@0`/`@erased` and `@ω`.
- `ex02_weaker_use_allowed`: accept; agx rejects (not yet supported). A relevant variable may be used irrelevantly: modalities are ordered.
- `ex03_stronger_use_rejected`: reject; agx rejects. An irrelevant variable cannot be used relevantly; `@irr` is the same modality as a dot.
- `ex04_positional_projections_on`: accept; agx rejects (not yet supported). In a positional system with boxed unboxings, a definition `@irr B` is checked in a context divided by `irr`, so it may use `@irr A`.
- `ex05_positional_projections_off`: reject; agx rejects. Without --irrelevant-projections, irrelevance has no boxed unboxing, so the same definition is rejected.
- `ex06_erased_boxed_unboxing`: accept; agx rejects (not yet supported). Erasure has boxed unboxings: `@0 unbox : @0 A → A` is definable.
- `ex07_pure_definition_unsupported`: reject; agx rejects. The manual describes `@unused B` in a module with `@unused A` as a top-level `M.B : @mixed Set → Set`, but pinned Agda 2.8.0 does not yet support polarity annotations on definitions.
- `ex08_flat_annotation`: accept; agx rejects (not yet supported). The flat modality `@♭` is a pure modality enabled by --cohesion; the type of a flat argument may only mention flat variables.
- `ex09_flat_needs_option`: reject; agx rejects. Without --cohesion, the flat annotation is not available.
- `ex10_positional_erased_parameter`: accept; agx rejects (not yet supported). An erased definition inside a module with an erased parameter may use that parameter; its type is `@0 B : @0 Set → Set` from outside.
- `ex11_positional_erased_misused`: reject; agx rejects. A non-erased definition in the same module may not use the erased parameter.
