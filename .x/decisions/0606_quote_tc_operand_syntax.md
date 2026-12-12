# Retain checked operands for unreduced TC quotation

Agda 2.8.0 lets `quoteTC` expose the structure of a checked operand
under the default normalisation setting. For example, it reflects
`suc zero + 3` as a definition application with nested constructors.
Evaluation for conversion already reduces that operand to the
natural literal four.

During a metaprogram, retain the checked operand of a fully applied
`quoteTC` alongside the resulting computation value. The association
uses value identity, since two computations can have definitionally
equal operands with different source forms. A bounded window retains
recent applications for the duration of the metaprogram. Checker
snapshots exclude active capture scopes.

Replay closed operands and operands whose free variables refer
directly into the metaprogram's current lexical environment.
Instantiate metavariables from recorded syntax. Keep the existing
withheld reflection for an operand whose syntax was lost, including
substitutions supplied only as evaluated arguments, and for forms
that the reflector cannot represent. Use normal-form readback when
the metaprogram requests normalisation.

The reflection fixture matches on an unreduced addition and a local
variable, compares two quotations of the same number with different
syntax, and checks normalisation of the same written operand. It also
checks a generated declaration that inspects its quotation.
Pinned Agda 2.8.0 accepts it. agx previously refused its first
unreduced inspection.

[Quotation and standard-library measurements](../bench/history/2026_12_12_tc_operand_syntax/README.md)

[Follow-up decision for syntax returned by TC computations](0646_retain_tc_result_syntax.md)
