# Displaying Agda strings

Compare a scalar implementation of `primShowString` with
[decision 0262](../../../decisions/0262_display_string_literals.md), which scans
printable ASCII runs in words. Both implementations check the same equality
proofs with `agx check --max-bytes 33554432 --max-steps 100000000 FILE`. The proof
in each file compares the computed string with the literal expected output.
Agda 2.8.0 also checks the representative escape proofs in `library.agda`.
The change preserves every outcome in the 2,919-file corpus, with 604 accepted
and zero incomplete results.

The plain string has 8 MiB of `a` bytes. The sparse string has three 2.5 MiB runs
of `a` separated by `猫` and LF, then by U+2028 and an ASCII digit. The dense
string repeats `猫😀Σ` 65,536 times and ends with ASCII `SO` and `H`.

Both release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. Each order uses three warmups and fifteen measured process
runs per lane. Median peak RSS grows by 32 KiB in each workload. An initial
word-scan trial called the scan at every Unicode scalar and added about 10%
instructions on the dense workload. Testing the leading byte first reduces
the added instructions to 1.8%.

| Input | Forward median ms, scalar / word | Reverse median ms, scalar / word | Median instructions, scalar / word |
| --- | ---: | ---: | ---: |
| Plain | 132.22 / 99.15 | 134.01 / 96.56 | 1,670M / 1,222M |
| Sparse | 204.59 / 137.67 | 204.48 / 139.05 | 2,628M / 1,748M |
| Dense | 19.02 / 19.12 | 19.08 / 19.42 | 243M / 247M |

[Samples](samples.csv)
