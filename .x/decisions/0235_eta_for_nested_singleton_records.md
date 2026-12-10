# 0235 Recognize nested singleton records

Eta makes two values of a record equal when every relevant field has a
singleton type. Decide this property from the applied constructor telescope.
Open each dependent field with a fresh rigid variable, and allow functions
whose result type is singleton at a fresh argument. Irrelevant fields retain
their existing shortcut.

A stack-local list tracks the record declarations being inspected and
stops cycles, including recursive types whose parameters change. Require
all record parameters before inspecting the fields. Resource accounting
applies to the telescope inspection and recursive calls.

Agda 2.8.0 and the native checker accept the nested singleton witness.
The executable case also checks that replacing the singleton with a
natural number field preserves the distinction between values.

[Corpus and timing results](../bench/history/2026_12_11_nested_eta_units/README.md)
