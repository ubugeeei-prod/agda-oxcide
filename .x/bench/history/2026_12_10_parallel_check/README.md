# Checking the specifications on several domains

Code and conditions are recorded in the [environment](environment.json).
[Raw samples](samples.csv) retain every run, none discarded; every run exited
0. The workload is one request to check the 68 tracked specifications of this
repository, about 1,850 definitions.

Wall time of the whole process in milliseconds, median with minimum and
maximum:

| Configuration | median | min–max | against one domain |
| --- | ---: | ---: | ---: |
| `--jobs 1` | 118.1 | 116.0–119.5 | 1.0 |
| `--jobs 2` | 64.1 | 62.9–66.7 | 1.8 |
| `--jobs 4` | 36.9 | 36.4–37.3 | 3.2 |
| `--jobs 8` | 24.8 | 23.7–26.7 | 4.8 |
| default (12 available) | 25.0 | 23.8–27.5 | 4.7 |
| one process per file | 507.9 | 472.7–510.9 | 0.2 |

What is printed is byte for byte the same for every number of domains.

## Reading the figures

Two effects are separate. Checking all files in one process instead of one
process each is 4.3 times faster on one domain: a process start costs about as
much as checking six of these files. Using eight domains is another 4.8 times.

Beyond eight domains nothing is gained on this workload. The files are small
and uneven, the largest takes several milliseconds on its own, and every
domain stops when any domain collects its minor heap. Which of these limits
the scaling was not measured.

## What this does not show

One machine, one run of each configuration, other sessions active. The files
are the repository's own specifications, which import only the embedded
builtin modules; nothing here measures a project whose modules import each
other, where the unit of parallel work would be a module in a dependency
graph, not a file named on the command line.
