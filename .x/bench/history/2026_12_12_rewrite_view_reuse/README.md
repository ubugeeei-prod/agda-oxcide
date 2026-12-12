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
