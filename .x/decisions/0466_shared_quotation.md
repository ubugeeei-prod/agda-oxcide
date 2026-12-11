# Share repeated values when quoting

Quotation reads an evaluated value back as a term. Evaluation shares a value
wherever an environment holds it, but quotation produced a tree and read every
occurrence of a shared value again, including the evaluation under each of
its binders. Module application quotes the instantiated type of every copied
definition. In agda-categories `Categories/2-Category`, the copy of
`up-to-iso-invˡ` from `Categories.Object.Terminal` grows from a 145-node
signature to a 10.2-million-node normal form, and that one quotation took
2.7 s of the 3.2 s check.

A quotation now counts the compound values it reads back. After 4,096 it
builds a table from a value's identity and binder level to the term already
produced for it, records every value it finishes from then on, and reuses
that term on the next occurrence. The output is
the same tree with shared subterms, so every consumer sees an equal term.
Metavariable solutions cannot change while a quotation runs, so a reused term
is the term the value would read back again. Reuse skips evaluation and never
adds a step, so a quotation takes no more steps than before, and a check that
ran out of steps before may now finish.

Identity has no stable address in the OCaml heap, so the table hashes the
value's structure with `Hashtbl.hash`, which reads a bounded prefix, and
compares candidates with physical equality. Probing stops after eight slots
and the table stops growing at 2^20 slots; a value that does not fit is read
back again as before. Values whose shapes agree within the hash's prefix
collide, so sharing among them is best effort, but the work per value stays
bounded. The table lives only for one top-level quotation.

The shared quotation is defined after the evaluator's recursive group, which
keeps its own quotation for level comparison, so the evaluator's code is
unchanged. Small quotations allocate one record and never build a table,
but the counter and the extra call on every compound value cost the
standard-library workloads 0.8% to 1.2% more instructions. Across all
1,187 standard-library modules the total fell by 0.13%, and agda-categories
`Categories/2-Category` retired 77.5% fewer instructions with 54.7% lower
peak RSS.

Alternatives considered: substituting the module arguments into the copied
signature instead of normalizing it repeated the normalization at every use
([rejected trial](../bench/history/2026_12_11_rejected_checker_trials/README.md)).
Hash-consing every term would make all quotations pay for hashing. Glued
evaluation, which keeps unfolded and folded forms side by side, would avoid
the large normal forms entirely but changes the kernel and its specification.

[Measurements](../bench/history/2026_12_11_shared_quotation/README.md)
