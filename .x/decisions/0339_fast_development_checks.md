# Overlap and reuse development checks

`./x check` ran its phases in series. The workspace audit, every Agda
specification, the toolchain and license audit, and the forced native build
each waited for the previous phase. Agda checked all 111 specifications with
`--ignore-interfaces` on every run, even when no source had changed.

## Overlap the native build

The full check starts `dune build --force @all @runtest @fmt` as soon as the
dependency audit has read Dune's external dependency report. Dune serializes
access to the build directory, so that report must come first. The naming,
I/O boundary, fixture, toolchain, license, and Agda checks run while Dune
compiles and tests. Its streams go to retained logs. The native phase replays
those logs into the progress view, follows them until Dune exits, and reports
the elapsed time from the start of the build.

A failed proof or audit interrupts the build and reaps it before the check
reports the failure. A failed build that ends while proofs are running stops
the proofs at once. `./x test` keeps the single native phase.

## Reuse unchanged proofs

A proof stamp lives under `.tools/check_cache/agda/`. Its key digests the
resolved Agda executable, the full argument vector, and the path and content
of every Agda source that the include directory exposes. Under Nix, the
`agda` wrapper names the store paths of the checker, its compiler, and its
library file, so a toolchain change also changes the key. Every invocation
keeps `--no-libraries`, `--ignore-interfaces`, `--safe`, and `--without-K`.

A stamp is written only after Agda exits 0, and only when the directory's
sources still match the inputs read before Agda started. An edit during the
run is therefore checked next time. A failed, interrupted, or unfinished
proof never produces a stamp. An edit to one file invalidates the proofs that
share its include directory, because Agda may import any of them. Remove
`.tools/check_cache/` to check every specification again.

## Measurements

These runs used an Apple M5 Pro with 15 cores and the pinned toolchain. The
baseline was commit 5eccd1e. Each warm run repeated `./x check` with no
source changes.

| Run | Before | After |
| --- | ---: | ---: |
| Cold `_build`, toolchain present | 244.9 s | not repeated |
| Warm full check | 20.8 s | 13.9 s |
| Agda phase, warm | 6.84 s | 0.07 s |

The remaining warm time is the forced native build. One test,
`.x/fixtures/conformance_test.exe`, ran for 8.4 s of its 9.7 s.

## Enter the development shell from a captured environment

`./x` and `nix run .#x` entered `nix develop` for every task. With
uncommitted changes, Nix cannot use its evaluation cache, so each entry
cost 1.6–4.9 s before the task started. The task runner now runs
`nix develop --profile .tools/nix/develop --command env -0` once for each
content of `flake.nix` and `flake.lock`. It records the variables the shell
adds or changes in `.tools/nix/develop_<digest>.env`. A variable that the
shell only prepended to, such as `PATH`, is stored as that prefix and
applied to the caller's current value. Session variables such as `TMPDIR`,
`PWD`, `SHELL`, and `TERM` are not recorded, because the shell's temporary
directory is removed when it exits. The profile is a garbage-collection
root for the captured store paths; without it the shell is captured again.

The runner then executes itself with the original argument vector. Before
this change, the shell re-entry dropped global options such as
`--output compact`.

With a dirty worktree, `./x toolchain` took 2.8–4.9 s through `nix develop`
and 0.45–0.53 s from the captured environment. Remove `.tools/nix/` to
capture the shell again.

## Fetch pinned fixtures shallowly

`./x setup` cloned the full history of all five fixture repositories in
series. The checks read only the pinned commits, as the CI checkout already
does with depth 1. Setup now runs `git submodule update --init --depth 1
--jobs 8`. A fresh clone took 24.5 s and 21 MB of submodule metadata instead
of 189.7 s and 1.4 GB. Existing checkouts at the pinned commits are unchanged.

## Run the oracle beside verification

On x64, CI ran the upstream oracle smoke baseline for 43 s after the native
check. The oracle needs only upstream Agda and the verification runner, so
it now has its own job on an 8 vCPU runner and uploads its logs as
`oracle-<sha>`. The verification jobs no longer wait for it.
