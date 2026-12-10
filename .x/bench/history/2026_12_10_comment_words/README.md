# Scan printable comment bytes by word

Compare the same files through the release `agx check --diagnostics compact`
CLI. Eleven process pairs alternate order for each file after three warmup
pairs. Both binaries must accept the file and report the same definition
count. The [environment and hashes](environment.json) record executable and
fixture identities. Retired instructions, cycles, and peak RSS come from
macOS `time -l`. Wall time is measured around the invocation.

The generated files each contain 4,096 lines built from four copies of
`abcdefghijklmnopqrstuvwxyz 0123456789 ` followed by a newline. The line
comment variant prefixes each line with `-- `. The block comment variant
encloses the whole run in `{-` and `-}` on their own lines. Each file starts
with a module header matching the filename and ends in `T : Set₁` and
`T = Set` on separate lines. The standard library control checks the pinned
`Function.Bundles` and its imports.

Retired instructions fall by about 35% on both comment workloads. The
standard library check stays within 0.2% on that measure. Retain the
[samples](samples.csv) for the timing and memory variation.

| Fixture | Before wall ms | After wall ms | Before instructions | After instructions | Before cycles | After cycles | Before peak RSS bytes | After peak RSS bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| line_comments | 27.37 | 25.47 | 67902606 | 44158644 | 27179699 | 21656192 | 9142272 | 9142272 |
| block_comment | 28.12 | 26.63 | 68196215 | 44073681 | 25785705 | 19638929 | 8077312 | 8044544 |
| stdlib_bundles | 130.41 | 125.77 | 558761395 | 557858324 | 232612225 | 225243896 | 27492352 | 27541504 |
