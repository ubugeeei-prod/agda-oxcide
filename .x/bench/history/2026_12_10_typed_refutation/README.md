# Typed constructor field comparison

Compare `a51bd6c` with the version that extends typed conversion from
fieldless records to functions returning records with irrelevant fields.
Both executables use OxCaml 5.4.0+ox and the native benchmark flags on an
Apple M5 Pro running Darwin 25.4.0.

Seven paired runs of the native workloads alternate binary order, with
two warmup batches and one measured batch per process. Checksums agree
across the [raw samples](samples.csv).

| Workload | Iterations per batch | Median wall time before / after | Median CPU time before / after | Bytes per operation before / after |
| --- | ---: | ---: | ---: | ---: |
| `agda_typing` | 128 | 68.20 / 68.60 ms | 65.30 / 65.87 ms | 1,705,640.63 / 1,705,640.63 |
| `agda_check` | 128 | 109.99 / 113.33 ms | 109.55 / 110.15 ms | 2,194,856.63 / 2,194,856.63 |

The CLI control repeats 256 equality proofs `(x y : Unit) → x ≡ y`
for one fieldless eta record. Both builds check 258 definitions.
Seven measured process pairs after one warmup pair give median wall
time 17.46 / 16.66 ms and median peak RSS 12,304,384 / 12,353,536 bytes.
[Fieldless record control samples](unit_samples.csv)
