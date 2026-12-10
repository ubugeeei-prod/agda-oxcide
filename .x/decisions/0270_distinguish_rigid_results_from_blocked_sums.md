# 0270 Distinguish rigid results from blocked sums

The zero case of natural addition returns the second addend. If that addend
is already stuck on a different rigid definition, the zero case cannot
produce a blocked application of addition. Use this fact when conversion
compares two applications of the natural addition builtin. The rule uses
both the stable blocker and the difference between the heads.

The colocated proof infers an addend while the second addend is a blocked
list length. `Data.List.Properties` advances past the implicit argument in
its cancellation proof.

[Corpus and timing results](../bench/history/2026_12_11_blocked_addends/README.md)
