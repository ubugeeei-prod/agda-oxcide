# Checking domains of lambdas over bounded sizes

Compare Dune native builds of `31b461f5` with and without the
[lambda domain check](../../../decisions/0543_inhabited_size_lambda_domains.md).
Both use the same pinned OxCaml toolchain on an Apple M5 with macOS
26.6.2.

Run each workload through `agx check` in a fresh process. Both builds
report all 768 definitions checked in each file. After three warmups,
take 15 samples per executable with alternating order. Elapsed times
include process startup and file loading. Peak RSS comes from
`/usr/bin/time -l`.

| Workload | Median elapsed ms, baseline / candidate | Median peak RSS KiB, baseline / candidate |
| --- | ---: | ---: |
| 768 definitions of type `Nat → Nat` implemented as `λ m → m` | 7.77 / 7.77 | 16,944 / 17,056 |
| 768 definitions with transitive bounded size evidence | 17.28 / 17.66 | 20,800 / 20,928 |

The sized workload imports `Agda.Builtin.Size` under `--sized-types`.
Each definition uses the following signature and right-hand side with a
distinct name.

```agda
f : (i : Size) (j : Size< (↑ ↑ i)) (k : Size< j) (l : Size< k) → Size< i → Size
f i j k l = λ m → m
```
