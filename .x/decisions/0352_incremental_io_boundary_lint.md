# Run the production I/O boundary audit through Dune

The full workspace verifier used to scan each production OCaml source and
interface during every invocation. Generate one sandboxed `lint` alias rule
per production directory using the same inventory as the direct audit. Each
rule has named source dependencies and calls the verifier with those paths.
The action audits the original syntax, so it can run independently of native
compilation. [Lint alias][lint] · [Rule fields][rule] · [Sandboxed actions][sandbox]

`./x check` includes `@lint` in its Dune graph. Dune schedules the directory
rules alongside the native build and tests. A generated rule depends on the
verifier executable, so a new audit policy invalidates prior results. The
`verify io-boundaries` command can still audit the complete tree directly.

On Dune 3.22.2, tracing `@lint` showed zero audit actions on an unchanged run.
`--force` executed 40 actions covering 133 source and interface files. A
scratch replay with two production directories ran exactly one action after
editing one interface, which failed with the expected boundary diagnostic.
Adding a test file ran zero actions. Adding a new production directory with a
forbidden I/O call generated one rule and failed the lint alias.

[lint]: https://dune.readthedocs.io/en/stable/reference/aliases/lint.html
[rule]: https://dune.readthedocs.io/en/stable/reference/dune/rule.html
[sandbox]: https://dune.readthedocs.io/en/stable/concepts/sandboxing.html
