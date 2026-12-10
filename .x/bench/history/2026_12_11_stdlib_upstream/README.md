# Fresh-process checks of standard library modules

Both checkers accept the same three files from Agda standard library v2.4 at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`. The agx release build at
`b4dce1d01b2b6939057c543abde2804d590ccc5a` reports 77, 1,021, and 2,148 definitions
for `Data.Nat.Base`, `Function.Bundles`, and `Algebra.Bundles`, respectively.
The upstream comparison uses pinned Agda 2.8.0. Every timed invocation exits 0.

Each command runs in a fresh process against a disposable copy of the same
fixture files. `--ignore-interfaces` tells upstream to check from source.
Upstream still writes interface files in that mode. For its existing-interface
measurements, the interfaces written by the source checks are present before
warmup. agx checks from source in every sample. All lanes use a normally warm
filesystem cache, three warmups, and eleven measured runs. Wall time includes
process startup and import handling. This comparison covers the three selected
roots and their imports. The full standard library outcome is tracked in the
[roadmap](../../../../agda-oxcide/roadmap.md).

The machine is an Apple M2 Max with 12 physical cores and 96 GiB RAM on macOS
26.6.2 (build `25G83`). Both executables are native arm64. The agx build uses
OxCaml 5.4.0-ox9, Dune 3.22.2, and the release profile. The sample tool is
Hyperfine 2.0.0. [Raw commands and samples](check.json)

## Results

Each measurement cell reports median wall time in ms, CPU time in ms, and
peak RSS in MiB, in that order.

| Module | agx from source | Agda from source | Agda with existing interfaces | Wall-time ratio, source / existing interfaces |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 26.79 / 25.79 / 18.86 | 2,791.97 / 2,787.87 / 114.42 | 315.38 / 306.85 / 81.81 | 104.2× / 11.8× |
| `Function.Bundles` | 62.13 / 60.95 / 26.14 | 7,764.55 / 7,747.30 / 235.81 | 649.28 / 632.80 / 124.58 | 125.0× / 10.5× |
| `Algebra.Bundles` | 76.93 / 75.68 / 29.52 | 10,324.61 / 10,311.41 / 379.72 | 847.80 / 836.79 / 149.36 | 134.2× / 11.0× |

These are single-root timings. Checking multiple roots, sharing checked
imports, and editing an existing project require their own measurements.

## Reproduce

Build agx at the recorded revision with `dune build --profile release
agda-oxcide/bin/agx.exe`. Extract `src` from the recorded fixture commit with
`git archive` into an empty working directory. For each root `FILE`, run these
commands in order under Hyperfine with `-N --warmup 3 --runs 11`. Set `SRC` to
the extracted `src`, `AGX` to the release executable, and `AGDA` to the
project's pinned Agda binary.

```sh
"$AGX" check --include "$SRC" "$FILE"
"$AGDA" --no-libraries --ignore-interfaces -i "$SRC" "$FILE"
"$AGDA" --no-libraries -i "$SRC" "$FILE"
```

agx executable SHA-256
`84b17f7081a8e290c66ab1a0a605f1a30fbb91aeea17aae271bba861628acdd6`.
Upstream executable SHA-256
`a7a3de9a19242622d5e11e56e9c77217718374e4d81de0aee27cfefa73b4edac`.
