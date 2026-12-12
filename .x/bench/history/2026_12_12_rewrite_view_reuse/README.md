# Reuse active rewrite rules across quiet imports

One serial check imports a module containing 256 postulates with identity
rewrite rules in one pragma, then 400 distinct small modules without
rules. Its final proof `fn255 42 ≡ 42` needs the imported rule after every
other import. Both release builds checked the proof with identical
stdout, stderr, and exit status.

Apple M2 Max, macOS arm64, pinned OxCaml 5.4.0+ox. Baseline `01430252`.
A warmup pair preceded 15 measured pairs of fresh `agx check --jobs 1`
processes, alternating which variant ran first. `/usr/bin/time -lp`
reported peak resident memory.

| Variant | Median wall | Median peak RSS |
| --- | ---: | ---: |
| Rebuild on every import | 37.19 ms | 18.63 MiB |
| Reuse when the list is unchanged | 29.86 ms | 18.08 MiB |

[Paired samples](imports.csv)

The six-module standard library control without rewrite rules gave
2,904.76 ms before reuse and 2,861.16 ms after it in nine paired runs.
Diagnostics and exit status matched. [Control samples](rule_free_control.csv)

The follow-up published the table once for the 256-rule pragma. In a
separate 15-pair run against `a7c5b518`, wall median fell from 29.19 ms
to 27.23 ms. Both medians used 18.08 MiB peak RSS. The check output
remained identical. [Follow-up samples](batched_pragma.csv)

The constructor-parameter validation follow-up used the same unchanged
workload as a control. Relative to `54d8a200`, wall medians were 28.82
and 28.49 ms in 15 pairs. Stdout, stderr, and exit status matched.
Other local verification was running during this control.
[Paired samples](constructor_parameter_controls.csv)

## One active head

The follow-up adds 4,096 separate `REWRITE` pragmas for one postulated
`f : Nat → Nat`. Rule `i` maps `f i` to `i + 1` for `i` from 0 through
4,095. The final two proofs use the oldest and newest rules. One warmup
pair preceded 13 alternating pairs of fresh release checks on the same
Apple M2 Max. Both variants produced identical stdout, stderr, and exit
status. Other local verification ran during the measurement.

| Variant | Median wall | Median user CPU | Median system CPU |
| --- | ---: | ---: | ---: |
| Rebuild after each pragma, `9b6469ec` | 474.11 ms | 418.67 ms | 8.59 ms |
| Share the existing bucket | 365.00 ms | 355.37 ms | 6.93 ms |

At 1,024 rules, the 21-pair wall medians were 54.59 and 50.81 ms, with
peak RSS medians of 19.98 and 19.03 MiB. The distinct-head import control
gave 38.71 and 36.16 ms across 15 pairs with the same median peak RSS.
The smaller elapsed shifts were comparable to the control's variation.

[4,096-rule samples](single_head_4096.csv) ·
[1,024-rule samples](single_head_1024.csv) ·
[Distinct-head control](single_head_distinct_control.csv)
