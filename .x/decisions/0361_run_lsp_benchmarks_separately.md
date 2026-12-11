# Run LSP benchmarks in a separate workflow

The LSP I/O workflow starts independently on pushes to main and on manual
dispatch. It uses the pinned release-build setup and existing x64 runner
class. Its own concurrency group and artifact keep its timings and status
independent of verification.

The same collector runs in both workflows. General CI selects the CLI and
in-process suites. The LSP workflow selects the stdio and import workloads
and retains their CSV, summary, and metadata together. Local collection
includes both suites by default.
