# Rejected checker performance trials

These trials ran on an Apple M5 Pro with macOS 26.4.1 and the pinned
OxCaml `5.4.0-ox9` development build, with a host load average between
50 and 80. Each kept the existing behavior or failed a contract, and none
was merged. Instruction counts are medians of paired, alternating fresh
`agx check` processes measured by `/usr/bin/time -lp`.

## Direct argument loops in the evaluator

Replacing `List.fold_left (apply st)` in `Eval` with a hand-written loop
was meant to remove a closure allocation and a generic application per
call. The optimizer already specializes the fold. At `948e5f7`,
`Data/Nat/Properties.agda` retired 4,026.3 M instructions before and
4,040.9 M after over 8 pairs, and the three-module batch 5,324.9 M and
5,347.9 M over 6 pairs.

## Token storage sized from the source length

Starting token storage at two slots per five bytes would allocate 45%
fewer slots across the standard library and retain 3% fewer than
starting at 64 and doubling. The lexer's allocation contract requires
that one long token does not allocate per byte; a 1 MiB single-token
source allocated 7,130,536 bytes with this change. The contract was kept.

## Word-at-a-time string order for scope maps

An OCaml comparison with the same order as `String.compare`, using
64-bit loads, was tested for the `Scope` name maps. Two million lookups
of standard-library words in an 8,000-entry map took 537–549 ms with
`String.compare`, 680–692 ms with byte-swapped word comparison, and
861–933 ms with `Source.common_prefix`. The runtime's `memcmp` path is
faster for these keys.

## Substituting arguments into copied signatures

Module application stores each copy's type as the quoted normal form of
its instantiated signature. In agda-categories' `Categories/2-Category`
one copy grows from 2,549 term nodes to 10.2 million. Substituting the
arguments syntactically instead stored the signature as written, but
later evaluation then repeated the normalization at every use: the
module retired 342,220 M instructions with an 11.5 GB peak RSS, against
39,790 M instructions and 376 MB before.
