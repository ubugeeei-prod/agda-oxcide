# ch35: Run-time irrelevance

Owned conformance cases for the Agda user manual page
[runtime-irrelevance](../../../git/agda/doc/user-manual/language/runtime-irrelevance.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 9 accept cases, agx accepts 0; of 8 reject cases, agx rejects 8.

- `ex01_erased_index`: accept; agx rejects (not yet supported). `@0` marks an argument as erased: the length index of `_∷_` is not present at run time.
- `ex02_needs_erasure_flag`: reject; agx rejects. The `@0` annotation is only accepted with the --erasure option.
- `ex03_erased_fold`: accept; agx rejects (not yet supported). Erased arguments may appear in higher-order function arguments too.
- `ex04_erased_definition`: accept; agx rejects (not yet supported). A definition marked `@0` may only be used in erased positions, such as types.
- `ex05_erased_definition_used`: reject; agx rejects. An erased definition cannot be used at run time.
- `ex06_erased_binding_used`: reject; agx rejects. An erased variable cannot be returned at run time.
- `ex07_erased_passed_on`: accept; agx rejects (not yet supported). An erased argument may be passed to another erased position.
- `ex08_erased_match_one_case`: accept; agx rejects (not yet supported). Matching on an erased argument is allowed when at most one case is valid: after matching the length, the vector has one possible shape.
- `ex09_erased_match_branching`: reject; agx rejects. Without matching the length first, matching the erased vector would determine the run-time length from erased data.
- `ex10_erased_ctor`: accept; agx rejects (not yet supported). A constructor may be erased; a clause matching it is checked in compile-time mode, so it may use erased names.
- `ex11_erased_ctor_used`: reject; agx rejects. An erased constructor cannot be used to build a run-time value.
- `ex12_erased_types`: accept; agx rejects (not yet supported). Data and record types may be erased by writing `@0` after the keyword, also in separate declarations and interleaved blocks.
- `ex13_erased_type_used`: reject; agx rejects. An erased type can only be used in erased positions; its constructors are erased, so no run-time value can be built.
- `ex14_erased_modules`: accept; agx rejects (not yet supported). Marking a module `@0` erases every definition inside it.
- `ex15_erased_projection_used`: reject; agx rejects. The projection of an erased record field is an erased definition.
- `ex16_erased_match_without_k`: reject; agx rejects. With --without-K, matching an erased equality proof on `refl` is not allowed: the constructor's type is indexed.
- `ex17_erased_match_k`: accept; agx rejects (not yet supported). With K (the default), the single valid `refl` case may be matched even though the proof is erased.
