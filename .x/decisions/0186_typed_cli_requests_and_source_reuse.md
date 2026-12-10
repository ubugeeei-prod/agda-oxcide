# 0186: Parse CLI requests and reuse source syntax

Parse the argument vector into a command before execution. A dump or
format-to-stdout command carries exactly one file. Checking, linting, proof
search, and formatting checks carry a first file and the remaining files.
Only checking carries worker settings, and only proving carries a search
budget. Option parsing owns the mutable argument accumulators.

For check, proof search, and HIR dump, parse the source once under the
requested limit. Resolve the module root from the resulting `Parse.t` and
pass that same tree to `Check.from_syntax` or `Prove.from_syntax`. The CLI
continues to handle absent imports, read errors, and exhausted budgets
distinctly. The lossless dump retains its token fallback for malformed input.

The native suite exercises a qualified module's import root through all three
commands. In 24 CLI scenarios, the new and baseline executables produced
byte-identical output and matching exit statuses. End-to-end measurements and
all samples are in [CLI parse-once benchmarks](../bench/history/2026_12_10_cli_parse_once/README.md).
