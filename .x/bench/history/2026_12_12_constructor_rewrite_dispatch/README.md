# Constructor rewrite dispatch on rule-free checks

Compare the constructor-head rule guard with `db9214fa` using the pinned
OxCaml 5.4.0+ox release build on an Apple M2 Max. A fresh serial `agx check`
process checks the six standard library modules listed in the
[rule-free rewrite benchmark](../../README.md#reducing-without-rewrite-rules).
Each variant ran one warmup process followed by nine measured processes.
The measured pairs alternate order. Exit status, stdout, and stderr agree
for every check.

| Baseline wall median | Changed wall median |
| ---: | ---: |
| 2,857.53 ms | 2,858.25 ms |

[Paired samples](samples.csv)

With the natural-head validation follow-up, repeating the protocol gave
2,830.55 ms before both changes and 2,865.40 ms after them. All six
outputs still agree. [Paired samples](natural_samples.csv)
