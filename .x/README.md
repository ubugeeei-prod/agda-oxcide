# Development workspace

Run development tasks through the owned native entrypoint:

```sh
./x setup
./x check
./x oracle
```

Nix bootstraps the small standard-library-only executable without an existing
opam switch. `setup` checks out the pinned fixtures and installs the pinned
OxCaml, Dune, and OCamlFormat development tools. The same task source is built
and tested with OxCaml in the workspace. Distributed agx executables do not use
this bootstrap or require these developer tools.

Nix is optional. With OCaml and opam already installed, use the source entrypoint
to initialize the pinned local switch:

```sh
./x setup
./x check
```

The [root README](../README.md#development) lists the system prerequisites.
`--system` preserves the caller's environment and never invokes Nix. It can be
combined with `--plan` in either order. The platform wrapper only selects the bootstrap; task logic stays in OxCaml.

The tracked `./x` launcher prefers the compiled native task executable and
otherwise selects Nix, OCaml, or opam for bootstrap. `x.ps1` provides the
PowerShell entrypoint. `./x --system` explicitly avoids Nix. Avoid launching tasks through `dune exec`:
tasks may invoke Dune themselves and must not retain a parent Dune build session.

| Task | Behavior |
| --- | --- |
| `setup` | Initialize fixtures and the pinned development switch |
| `build` | Compile all targets with development warnings |
| `test` | Run native and integration tests |
| `check` | Check formatting, dependency boundaries, licenses, specifications (upstream Agda and agx), and tests |
| `fmt` / `fmt-check` | Apply / verify source formatting |
| `oracle` | Check compatibility fixtures with pinned upstream Agda |
| `toolchain` | Print resolved developer tool versions |
| `bench` / `bench-agda` | Measure primitives / production checking stages |
| `profile` | Sample heap allocations with source locations |
| `benchmark` | Retain raw measurements and their environment |
| `dashboard` | Render the README figure after a successful `check` |
| `mutate` | Report mutants of a directory that its tests do not notice |

Tests report live phase and group progress, with the running `should …` behavior
on interactive terminals. Use `./x --output compact test` for concise phase
summaries. Complete child stdout and stderr remain in `.tools/check_logs/`, and
failures include the log paths and a bounded excerpt.

`--plan` prints exact argument vectors without executing commands. Tasks do not
interpret command text through a shell. Child failures stop the task and retain
their exit status. The native integration harness captures stdout and stderr
separately, bounds captured bytes and elapsed time, and reaps timed-out children.

[Decisions](decisions/) record rationale; implementation documentation stays
beside the corresponding source. [Fixtures](fixtures/README.md) retain their
licenses and pinned revisions. [Benchmarks](bench/README.md) preserve raw samples;
[remote validation](remote_development.md) describes the CI and Testbox workflow.
