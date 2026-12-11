# 0297 Skip the termination walk without group calls

The termination checker reconstructs the environment of each branch to
compare recursive call arguments with the original parameter patterns.
This can repeatedly copy and refresh a section telescope for a function
that makes no call to its recursive group.

Scan the checked case tree for references to group members and for
metavariables. A metavariable can hide a call in its instantiated term, so
either finding sends the entire function through the established
termination check. The scan covers bound-definition terms and branch
bodies, including function types and erased arguments. Charge the existing
step budget for tree visits and check the borrowed term scan with a strict
zero-allocation contract.

[Reproducible workload and timings](../bench/history/2026_12_11_termination_scan/README.md)
