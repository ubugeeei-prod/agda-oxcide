# 0262 Display string literals

`primShowString` uses Agda's display rules for Unicode and ASCII controls.
Share the scalar escape spellings with `primShowChar`. Insert the protective
separator before a digit following a decimal escape and before `H` following
the `SO` escape. The colocated Agda cases check empty strings, printable
Unicode, quotes, backslashes, and both separator rules.

Measure the escaping overhead before allocating output. Charge the evaluation
budget for the input-sized portion, delimiters, and each additional escape
byte. Allocate the exact output and copy unchanged runs directly. Scan the
printable ASCII runs a word at a time under a checked zero-allocation contract,
and use scalar decoding where the leading byte cannot start such a run.

[Timing samples and corpus results](../bench/history/2026_12_11_show_strings/README.md)
