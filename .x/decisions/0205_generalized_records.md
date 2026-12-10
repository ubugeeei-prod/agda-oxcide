# 0205: Generalize records as whole arguments

A metavariable for a generalizable variable of record type stands for a
single implicit argument. Eta-expanding it during elaboration replaces it
with field metavariables before the signature is abstracted. Those fields
do not stand for the declared variable and may remain unsolved.

Keep the record as one metavariable while settling its type obligations.
Equations can still solve it in the ordinary way. Other record metavariables
retain eta-expansion, including the inference of empty records.

The tests check a record over two universe levels, its use as a parameter of
two exported record types, and evaluation after implicit instantiation.
The pinned upstream checker accepts the corresponding source.
[Corpus and timing results](../bench/history/2026_12_11_generalized_records/README.md)
