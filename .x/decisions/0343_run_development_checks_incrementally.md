# Run development checks incrementally

Use Dune's dependency graph for the usual `./x check` and `./x test`.
The conformance action declares its fixture manifest, owned fixtures,
processor specifications, and Agda files in the pinned checkouts. Run the
checker against Dune's sandbox so it reads the same files that Dune tracks,
including transitive imports. Dune treats the checkouts as data directories.
[Dependency specification][deps]

`--full` passes `--force` to Dune and reruns upstream Agda proofs. The
completed checks can populate the proof cache. `--no-cache` implies
`--full`, disables Dune's shared cache for the build and its child actions,
and bypasses reads and writes of Agda proof stamps. Dune can still use
unchanged artifacts already present in the build directory. [Dune cache][dune]

CI uses `check --full --no-cache`. Forced checks write the verification
report used by the dashboard because their test count covers the whole suite.
Snapshot proposal collection also forces the requested test actions.

On the warm workspace at `88e4635`, Hyperfine measured 5.94 seconds before
the change (two runs) and 2.35 seconds after it (three runs). Peak memory
reported by Hyperfine rose from 176.5 to 238.2 MiB while Dune tracks the
fixture files. An unchanged run reused all 112 proof results and ran no
native test actions. `./x check --full --no-cache` ran all 112 upstream
proof checks and passed all 1,360 native and integration cases.

A scratch replay used the same conformance action and executable. It reused
the result on unchanged inputs. Adding invalid UTF-8 to its copy of the
transitive import `Data/Nat/Base.agda` caused Dune to rerun the action and
the checker to report a lexical failure in that imported file. Restoring
the import restored the passing result.

[deps]: https://dune.readthedocs.io/en/stable/concepts/dependency-spec.html
[dune]: https://dune.readthedocs.io/en/stable/reference/config/cache.html
