# Contributing

Run `./x setup` from the repository root to initialize the pinned development
environment. See the [development setup](README.md#development) and
[task reference](.x/README.md) for prerequisites and commands.

## Verification

| Command | When to use it |
| --- | --- |
| `./x check` | Run the workspace audits and verify your changes. Dune reruns native tests whose dependencies changed, and the upstream Agda phase reuses proofs with matching inputs. |
| `./x test` | Iterate on the native tests with the same Dune dependency tracking. |
| `./x check --full` | Rerun every native test and upstream Agda proof and write a full verification report. |
| `./x check --full --no-cache` | Reproduce CI verification locally. This also bypasses Agda proof stamps and Dune's shared build cache. |

Full verification uses Dune's `--force` for test actions and reuses unchanged
compilation artifacts in the local build directory. When adding a test that
reads files, declare its inputs in Dune, including files reached through fixture
imports. In the pinned development environment, `dune build @lint` runs the
production I/O boundary audit and `dune build @@self` runs the agx checks of
colocated Agda specifications and their smoke fixtures.
See the [incremental verification decision](.x/decisions/0343_run_development_checks_incrementally.md)
for the implementation and measurements.
