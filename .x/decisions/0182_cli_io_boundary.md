# 0182: Keep external I/O at the CLI boundary

`Cli.run` takes arguments, a source reader, and a console, and returns an
exit status. Its private handler interprets typed requests for bounded source
reads, console operations, and the LSP transport. The native entrypoint owns
the file and standard stream handles. The in-memory test runs the same
driver with a map of sources and two output buffers.

The driver is a private executable library. Dune's dependency report lists
private names as external, so verification resolves a private library only
against a declaration in the requesting directory and audits its own
dependencies as well.

Source requests distinguish standard input, a required file, and an optional
import. The reader reports a byte limit and an I/O failure as separate cases.
The driver chooses candidate paths and charges the input budget. Each native
read closes its file before resuming the command. The parser and type checker
use their existing source and loader arguments. Checking and IR rendering
produce immutable outcomes before the driver writes them, including the
recoverable lossless dump and its diagnostic.

On the pinned compiler both `Effect.perform` and `Effect.Safe.perform` are
nonportable. Parallel checks receive the same portable reader explicitly and
return their outcomes in file order. Console operations stay on the caller.
The private CLI handler uses the native `Effect.perform` with its JS-backend
alert disabled only at that call site. Moving the CLI driver to a JS backend
would require revisiting this choice.

## Evidence

- An unreadable import in a parallel check previously exited 70. A native CLI
  test now observes exit 4 and the same prior output and I/O diagnostic as a
  serial check.
- The in-memory check selects the first include directory and succeeds at the
  imported file's exact byte limit. One byte below returns exit 3 with the
  imported path and keeps the earlier file's output, with both one and two jobs.
- The handler test observes a backend exception at the performing call and
  writes to the same console after catching it. The colocated Agda models
  specify candidate selection and which read requests admit absence.
- A before-and-after comparison against `e2d6d74` matched exit status, stdout
  and stderr across seven commands covering checking, IR dumping, formatting
  and proof search.
- On macOS arm64 with OxCaml 5.4.0-ox9, hyperfine 2.0.0 measured 24 runs per
  command after four warmups. Mean wall time for `agx check identity.agda`
  was 1.9 to 2.0 ms (+1.7%, 5.0 MiB peak RSS for both). The pinned standard
  library's `Data/Nat/Base.agda` with its source directory on the include
  path was 14.2 to 14.4 ms (+1.6%, 19.1 MiB for both). The wall-time
  differences were on the order of the sample standard deviations.
