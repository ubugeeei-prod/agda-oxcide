# OxCaml probes, allocation contracts, and functor inclusion

Verified with `5.4.0-ox9` (`5b5f19c`) on macOS arm64. The
[cheat sheet](../../AGENTS.md#oxcaml-cheat-sheet) points here for project
examples. Copy the runnable examples from the
[skill reference](https://github.com/mizchi/skills/blob/main/oxcaml/references/oxcaml_extensions.md)
into a scratch directory.

## Check a caller's allocation contract

Compile the real [`Source` interface](../../lib/text_source/source.mli) and
[implementation](../../lib/text_source/source.ml) with `-opaque -g -O3
-zero-alloc-check all`. The strict client checks a common seven-byte prefix,
the differing eighth byte, and a requested length outside both sources.
All three assertions pass. Removing only the interface's
`[@@zero_alloc strict]` from `equal_slice` leaves the implementation
compilable and makes the client fail with `called function may allocate`.
The interface matters when Flambda cannot inspect the callee.

The JSON parser has two adjacent examples. The ASCII kernel is strict,
while the scanner that can construct an offset-bearing exception uses
the relaxed check. A minimal offset-check example accepted a backtraced,
escaping exception with `-g`. It rejected the same path with `strict`,
`raise_notrace`, or no `-g`. A checked caller that catches the exception
and returns normally was also rejected. A boxed-pair function with
`[@zero_alloc opt]` passed with the default checks and failed with
`-zero-alloc-check all` under the same optimization flags.
[Zero_alloc checker](https://oxcaml.org/documentation/miscellaneous-extensions/zero_alloc_check/) · [JSON scanning](../../lib/json/json.ml)

## Check tracing support before instrumenting

`ocamlopt -config-var probes` reports `false` on the workspace's macOS
compiler. `-probes` is rejected. The test program compiled with
`-no-probes` and verified that consuming a block returned the same
length and left the trace counter at zero. The pinned configure logic
supports Linux arm64 and amd64 compiler emission. Runtime activation
was outside the macOS run. Verify it independently with a compatible
tracer before relying on it in a deployed configuration.

Keep observation separate from correctness. In this project, a
trace handler can update a counter for a whole scan chunk without
performing process I/O. Reporting still belongs to the
[executable boundary](../../agda-oxcide/bin/agx.ml). Before putting a
probe in a checked kernel, compile with tracing enabled to test the
handler's allocation behavior.
[Tracing probes](https://oxcaml.org/documentation/miscellaneous-extensions/probes/) · [Pinned compiler configuration](https://raw.githubusercontent.com/oxcaml/oxcaml/5b5f19c242ee617ba50e88a43d89fb45afb744bd/configure.ac)

## Derive operations from the enclosing module

The byte-range example defines the representation and both endpoints,
then derives `width : t -> int` using `include functor Width`. Its
signature uses `include functor module type of Width` and keeps `t`
abstract. Nonempty and empty ranges pass. Defining an endpoint after
the include fails the functor parameter check. A functor with a
trailing unit argument also passes on the pin. Stock OCaml 5.5.2
rejects the extension syntax in this example.

Use this shape when the enclosing module supplies the input. An
application to a separate module, as in
[`Map.MakePortable (String)`](../../agda-oxcide/semantics/scope/scope.ml),
is already explicit and requires no enclosing-module composition.
[Include functor](https://oxcaml.org/documentation/miscellaneous-extensions/include-functor/)
