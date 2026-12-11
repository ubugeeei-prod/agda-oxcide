# Embed Agda.Builtin.Reflection.External and refuse execTC

`Reflection.External` of the standard library and the owned case
`ch49/ex18_exec_needs_flag` stopped at "module not found" for
`Agda.Builtin.Reflection.External`.

## Decision

agx embeds the module as Agda 2.8.0 ships it, without its JavaScript
pragma. It binds `execTC` to `AGDATCMEXEC`, which the interpreter of
[`0541_run_metaprograms`](0541_run_metaprograms.md) now knows. Running it
fails with Agda's `NeedOptionAllowExec` text, "Option --allow-exec needed
to call external commands from macros". This is a type error of the
computation, so `catchTC` catches it, as in Agda.

agx keeps refusing the `--allow-exec` option itself as unsupported. With
it, the checker would run programs while it checks, and agx owns process
I/O only at its entry point. Agda also refuses the option under `--safe`.

## Evidence

Pinned Agda 2.8.0 rejects `ex18` at `23.12` with that text, and agx now
does the same. Agda accepts a computation whose `catchTC` handler recovers
from the error, and so does agx (`metaprograms_test.ml`).
