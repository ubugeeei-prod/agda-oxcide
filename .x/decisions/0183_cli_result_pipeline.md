# 0183: Compose CLI failures with Result

The CLI follows [Railway Oriented Programming](https://fsharpforfunandprofit.com/rop/)
at the command boundary. Bounded reads, checking, and rendering pass success
through `Result.bind` and `Result.map`. A typed failure skips the remaining
stages. Formatting the failure decides its exit status and output. Console
effects still perform the actual writes.

An import search continues on `Ok None` and stops on `Error`, where a byte
limit and a failed read have separate cases. `Check.loader` still accepts
an optional source. A local exception in `with_loader` bridges that
signature and is immediately converted back to `Error` outside checking or
proving. Command arguments, console exceptions, and protocol exceptions are
translated at the command entry point.

Parallel checks return bounded diagnostic text in input order and release the
source on the worker. The renderer also supports a rejected lossless dump
carrying recovered output alongside its diagnostic. Resource exhaustion
publishes no recovered dump.

## Evidence

- Twenty-five CLI invocations matched `ed06344` byte for byte on both streams
  and returned the same exit statuses. The comparison covered checking,
  parallel import errors, partial lossless dumps, JSON and color diagnostics,
  formatting, linting, proof search, and LSP framing.
- The native test presents an unreadable preferred import and a valid fallback.
  Check, prove and HIR dump report the read error. Serial and parallel check
  only print the successful file that precedes the error.
- The in-memory CLI test injects a stdout failure and observes exit 4 with
  the I/O diagnostic.
