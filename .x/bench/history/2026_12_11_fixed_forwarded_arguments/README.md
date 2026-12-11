# Conversion with fixed forwarded arguments

Compare `30fc97010b476b2c864c2a9339c4a86bfc776ddb` with
`eec529bf395b1d740208f519db744b018c21f669`. Both release executables use
OxCaml 5.4.0-ox9 and Dune 3.22.2. This run uses the same standard library
pin, eleven roots, three controls, and sample procedure as the
[sequential let replay](../2026_12_11_sequential_let_shadowing/README.md).

Ten roots have a first typing diagnostic at 485:53 in
`Data.List.Relation.Unary.Any.Properties` on the baseline. All ten now reach
an unsolved argument at 690:3 in that module. One root succeeds in both
lanes. The pinned Agda 2.8.0 executable accepts `Any.Properties`.

Each of the three accepted controls produces identical standard output and
exit codes in both lanes. Other workloads ran on the host during collection.
The elapsed time variation prevents a wall-time conclusion from this run.

| Module | Median elapsed ms, before / after | Median instructions change | Median cycles change | Median peak RSS change |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 70.91 / 57.97 | −0.23% | −14.44% | +0.16% |
| `Function.Bundles` | 108.83 / 101.12 | −0.09% | +3.76% | +0.21% |
| `Algebra.Bundles` | 133.60 / 145.22 | +0.02% | +1.99% | −0.28% |

[Control samples](samples.csv) · [Compatibility replay](replay.csv)

See [decision 0323](../../../decisions/0323_compare_fixed_forwarded_arguments.md)
for the conversion rule and the test cases.
