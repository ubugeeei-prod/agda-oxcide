# 0294 Keep public import parameters independent

An unapplied module imported and opened publicly inside another module
keeps its own parameter telescope. The enclosing module is applied using
its own telescope. The re-exported names still take the independent
parameters at the point of use.

Apply the existing treatment for unapplied public openings to unapplied
public `open import` declarations. Mark only the scope introduced by the
opening. The qualified import retains the original module scope for an
explicit application.

[Corpus and timing results](../bench/history/2026_12_11_independent_import_parameters/README.md)
