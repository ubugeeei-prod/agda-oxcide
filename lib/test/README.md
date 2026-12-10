# Named behavioral tests

Keep unit tests beside the implementation and specification. Start with the suite
and give each behavior a nearby setup, action, and assertion. Use explicit
expected values and narrow exception expectations. Keep large boundary matrices
inside a named property case.

```ocaml
let describe, expect, to_equal = Test.(describe, expect, to_equal)

let () =
  describe "text" @@ fun it ->
  it "should preserve embedded zero bytes" (fun () ->
      expect (String.length "a\000b") |> to_equal 3);
  it "should preserve object identity" (fun () ->
      let value = ref 1 in
      expect value |> to_be value)
```

The callback registers cases with `it`. Cases run in declaration order after
registration completes. `to_equal` compares values structurally, and `to_be`
checks object identity. Supply `~show` to `to_equal` when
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
