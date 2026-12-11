# ch41: Pragmas

Owned conformance cases for the Agda user manual page
[pragmas](../../../git/agda/doc/user-manual/language/pragmas.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 10 accept cases, agx accepts 3; of 9 reject cases, agx rejects 9.

- `ex01_display_form`: accept; agx rejects (not yet supported). DISPLAY declares how an application is printed; its sides are scope checked but not type checked.
- `ex02_display_unknown_name`: reject; agx rejects. Display forms are scope checked: an unknown name is reported (as a warning, made fatal here by --warning=error).
- `ex03_injective`: accept; agx rejects (not yet supported). INJECTIVE lets the pattern-matching unifier treat a type former as injective.
- `ex04_injective_missing`: reject; agx rejects. Without the pragma, `Fin m ≡ Fin n` cannot be unified by injectivity.
- `ex05_injective_for_inference`: accept; agx rejects (not yet supported). INJECTIVE_FOR_INFERENCE lets inference solve `reverse ?l = reverse []` by `?l := []`, a local form of lossy unification.
- `ex06_inline_noinline`: accept; agx accepts. INLINE forces inlining and NOINLINE prevents automatic inlining.
- `ex07_inline_ctor`: accept; agx rejects (not yet supported). An INLINE coinductive constructor is translated to copatterns, so the corecursive `nats` passes the termination check.
- `ex08_ctor_not_inlined`: reject; agx rejects. Without the pragma, the constructor application does not guard the call.
- `ex09_non_covering_block`: accept; agx rejects (not yet supported). NON_COVERING may precede a block of mutually defined partial functions.
- `ex10_not_projection_like`: accept; agx rejects (not yet supported). NOT_PROJECTION_LIKE turns off projection-likeness for one function, after its definition.
- `ex11_not_projection_like_early`: reject; agx rejects. The function must be defined before the pragma can affect it; earlier, its name is not in scope (a warning, made fatal by --warning=error).
- `ex12_options_pragma`: accept; agx accepts. OPTIONS pragmas at the top of a file set file-local options; several pragmas and several options per pragma are allowed.
- `ex13_options_unknown`: reject; agx rejects. An unrecognised option is an error.
- `ex14_options_misplaced`: reject; agx rejects. OPTIONS pragmas must come before the top-level module header; a later one is useless (a warning, made fatal by the first pragma).
- `ex15_warning_on_usage`: accept; agx accepts. WARNING_ON_USAGE attaches a warning to a name and WARNING_ON_IMPORT to the module; warnings do not make checking fail.
- `ex16_usage_warning_fatal`: reject; agx rejects. With --warning=error, a use of the deprecated name fails.
- `ex17_imported_warning_fatal`: reject; agx rejects. Importing a module with WARNING_ON_IMPORT raises its warning.
- `ex18_unknown_pragma`: reject; agx rejects. Only the pragmas in the index are recognised.
- `ex19_static_eta`: accept; agx rejects (not yet supported). STATIC and ETA from the index of pragmas, outside --safe.
