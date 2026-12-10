# Named behavioral tests

Keep unit tests beside the implementation and specification. Give each behavior a
small named function, create fresh state within the case, and list cases at the end
of the file. Use explicit expected values and narrow exception expectations. Keep
large boundary matrices inside a clearly named property case; do not replace them
with a handful of examples during cleanup.

Use `describe`, `it`, and `expect` to make each contract readable:

```ocaml
open Test_support

let () =
  describe "text"
    [
      it "should preserve embedded zero bytes" (fun () ->
          expect (String.length "a\000b") |> to_equal 3);
      it "should preserve object identity" (fun () ->
          let value = ref 1 in
          expect value |> to_be value);
    ]
```

Extract longer exercises into small named functions. `to_equal` compares values
structurally; `to_be` checks object identity. Supply `~show` to `to_equal` when
the value needs a useful failure rendering. The expectation wrapper is unboxed,
and its constructor has a compiler-checked zero-allocation contract. `it` requires
a description starting with `should `. Existing explicit assertions remain
available for matrix checks and specialized diagnostics.

`./x test` summarizes live counts on one terminal line, then retains phase totals.
`./x --output compact --color never test` keeps concise phase summaries for AI
agents. Both retain every named behavior in full stdout and stderr logs under
`.tools/check_logs/`.

The runner adds the suite and case name to failures while preserving the original
backtrace. Unexpected infrastructure errors fail the suite. The safe Agda model
proves fail-closed outcome aggregation; it does not refine OS output or runtime
exception machinery. This package is test infrastructure, not a production runtime
dependency.
