# ch38: Instance arguments

Owned conformance cases for the Agda user manual page
[instance-arguments](../../../git/agda/doc/user-manual/language/instance-arguments.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 12 accept cases, agx accepts 0; of 8 reject cases, agx rejects 8.

- `ex01_double_braces`: accept; agx rejects (not yet supported). Instance arguments use `{{ }}` or `⦃ ⦄`; an instance argument in the context solves the instance argument of a call.
- `ex02_it`: accept; agx rejects (not yet supported). `it` applies instance resolution to an arbitrary goal; the name of the instance argument may be omitted.
- `ex03_no_candidates`: reject; agx rejects. Without a declared instance, resolution fails.
- `ex04_class_as_tuple_type`: accept; agx rejects (not yet supported). A record plays the role of a type class; `open R {{...}}` turns its fields into functions taking an instance argument.
- `ex05_local_candidate`: accept; agx rejects (not yet supported). Instances may be declared locally in a let expression.
- `ex06_recursive_instances`: accept; agx rejects (not yet supported). Instances may take instance arguments, filled in recursively: `Eq (List Nat)` is solved by `eqList {{eqNat}}`.
- `ex07_search_depth`: reject; agx rejects. Instances are not termination checked; a looping instance is cut off by the instance search depth.
- `ex08_hidden_candidate`: accept; agx rejects (not yet supported). A private instance is only available inside its module; outside, the public instance is used.
- `ex09_ctor_candidate`: accept; agx rejects (not yet supported). A constructor with only implicit arguments may be an instance; here `refl` discharges arithmetic side conditions.
- `ex10_ctor_candidate_fails`: reject; agx rejects. `mkFin 5 : Fin 5` needs `6 - 5 ≡ 0`, which no instance provides.
- `ex11_qualified_instances`: accept; agx rejects (not yet supported). By default, instances only in scope under a qualified name are still candidates.
- `ex12_no_qualified_instances`: reject; agx rejects. With --no-qualified-instances, the module must be opened first.
- `ex13_dependent_instances`: accept; agx rejects (not yet supported). An instance argument may quantify over an implicit argument: `{{∀ {x} → Eq (B x)}}` provides equality on every fibre of `Σ A B`.
- `ex14_overlapping_rejected`: reject; agx rejects. By default, overlapping candidates are an error: `pretty-show` and `pretty-list` both apply to `Pretty (List Nat)`.
- `ex15_overlappable`: accept; agx rejects (not yet supported). Marking the general instance OVERLAPPABLE lets the strictly more specific `pretty-list` win.
- `ex16_same_specificity`: reject; agx rejects. Candidates of the same specificity stay ambiguous even when both are marked OVERLAPS.
- `ex17_incoherent`: accept; agx rejects (not yet supported). Marking the candidate that should not be used INCOHERENT resolves the ambiguity.
- `ex18_no_backtracking`: reject; agx rejects. Without backtracking, the `zero` and `suc` membership instances overlap for `1 ∈ 1 ∷ …`.
- `ex19_backtracking`: accept; agx rejects (not yet supported). With --backtracking-instance-search, the instance arguments of the candidates are searched first, leaving a unique solution.
- `ex20_explicit_argument_candidate`: reject; agx rejects. An instance with an explicit argument can never be used, which Agda reports (as a warning, made fatal by --warning=error).
