# Structural parameters on demand

`ddf96787` made termination checking without K read, for every function
of a group, which parameters may count for structural descent. That
evaluates the function's type telescope and the target of each domain, and
it ran before the walk even when the walk recorded no call. Paired
Valgrind counts on `Data/Nat/Properties.agda` put the cost at 1.9% of the
check: 2,366.5 M instructions with `ddf96787` reverted at `67a12a9` and
2,412.4 M with it. Most of the increase was evaluation and environment
lookup. The other code changes in that range, `a7314656` (abstract and
opaque blocks) and `0418b737` (instance search), changed the count by
0.1%.

The termination checker now reads a caller's structural parameters the
first time it records a call from that caller. It restores the group's
case trees while it does so, so the types are evaluated in the same
environment as before the walk. Its outcomes are unchanged. A group whose
walk records no call no longer pays for the telescope, and the checker
consumes fewer steps.

## Method

Release builds of `agda-oxcide/bin/agx.exe` at `011fadf` and the same
tree with this change, measured on a dedicated Blacksmith testbox
(`blacksmith-32vcpu-ubuntu-2404`, AMD EPYC, Linux 6.6) as in the
[variable operand comparison](../2026_12_11_variable_operands/README.md):
Valgrind `cachegrind` instruction counts, `perf stat -e task-clock` medians
of 11 alternating runs, and GNU `time` peak RSS. Fixtures are pinned at
standard library `2a5a0dec` and agda-categories `02be9337`.

| Workload | Instructions M, before / after | Change | Task clock ms, before / after | Peak RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 2,417.4 / 2,376.9 | −1.7% | 167.1 / 164.2 | 86.2 / 86.2 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 3,290.5 / 3,230.6 | −1.8% | 225.1 / 217.4 | 101.2 / 100.2 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 1,403.5 / 1,381.1 | −1.6% | — | 54.2 / 54.2 |
| `Data/List/Properties.agda` | 4,088.1 / 4,014.8 | −1.8% | — | 119.1 / 119.6 |
| agda-categories `Categories/2-Category.agda` | 5,067.6 / 5,039.4 | −0.6% | — | 119.2 / 119.9 |

Every workload gave the same stdout, diagnostics, and exit status with
both builds. All 1,187 standard-library modules, one per process, gave
identical output and exit status: 812 exit 0 and 375 exit 1 at `011fadf`, and again after rebasing onto `ec7179f`, 818 exit 0 and 369 exit 1. The
termination tests and the feature-case parity suite pass unchanged.

[Instruction samples](instructions.csv) · [Task-clock samples](task_clock.csv)
