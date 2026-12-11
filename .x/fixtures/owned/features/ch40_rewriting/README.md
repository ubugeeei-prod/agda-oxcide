# ch40: Rewriting

Owned conformance cases for the Agda user manual page
[rewriting](../../../git/agda/doc/user-manual/language/rewriting.lagda.rst).
Each case runs as `agda --no-libraries -i .x/fixtures/owned/features <file>`
with its own `OPTIONS`. The agx status records `agx check` at the commit that
added the case. A reject case that agx accepts is a parity gap.

agx status: of 9 accept cases, agx accepts 0; of 7 reject cases, agx rejects 7.

- `ex01_overlapping_rules`: accept; agx rejects (not yet supported). Rewrite rules make `m + zero` and `m + suc n` compute, so the naive commutativity proof goes through.
- `ex02_without_rules`: reject; agx rejects. Without the rules, `n + zero` does not reduce to `n`.
- `ex03_needs_rewriting_flag`: reject; agx rejects. REWRITE pragmas need the --rewriting option.
- `ex04_postulated_head`: accept; agx rejects (not yet supported). A rule may have a postulate as its head symbol; afterwards the postulate computes.
- `ex05_type_rewriting`: accept; agx rejects (not yet supported). Rules may rewrite types: once `A` rewrites to `Nat`, `zero : A`.
- `ex06_unbound_rhs_name`: reject; agx rejects. Every variable of the rule must occur in a pattern position of the left-hand side.
- `ex07_reducing_lhs`: reject; agx rejects. The left-hand side must be neutral; `zero + n` already reduces.
- `ex08_bound_name_head`: reject; agx rejects. The head of the left-hand side must be a postulate, a defined function or a constructor, not a variable.
- `ex09_confluence_missing_join`: reject; agx rejects. The rules `f zero ↦ zero` and `f x ↦ suc zero` overlap at `f zero` with different results, which --confluence-check reports.
- `ex10_confluence_joined`: accept; agx rejects (not yet supported). Adding the rule for the overlap `zero ⊕ zero` restores confluence.
- `ex11_local_confluence`: accept; agx rejects (not yet supported). --local-confluence-check checks only local confluence; the joinable overlap is accepted.
- `ex12_custom_relation`: accept; agx rejects (not yet supported). Any relation whose last two arguments are visible can be registered as the REWRITE builtin.
- `ex13_custom_relation_hidden`: reject; agx rejects. A relation whose final arguments are hidden does not qualify.
- `ex14_rules_helper`: accept; agx rejects (not yet supported). A module with a private rule rewriting `A` to `Nat`; the next cases import it.
- `ex15_rules_reexported`: accept; agx rejects (not yet supported). An intermediate module that imports the rules (without re-exporting any names).
- `ex16_rules_transitive`: accept; agx rejects (not yet supported). Rewrite rules are imported transitively, even private ones: importing only the intermediate module still makes `A` compute to `Nat`.
