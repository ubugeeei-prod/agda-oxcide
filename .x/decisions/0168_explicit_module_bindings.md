# Declare names brought into scope

Use a qualified call for an occasional dependency. A binding can introduce
several frequently used values together while keeping each name visible at the
top of the file.

```ocaml
let describe, expect, to_equal = Test.(describe, expect, to_equal)

let () =
  describe "text" @@ fun it ->
  it "should preserve embedded zero bytes" (fun () ->
      expect (String.length "a\000b") |> to_equal 3)
```

The local open applies to the tuple expression. The binding introduces only
the values on its left. Qualify constructors and types, and prefer a short
module alias where several operations share a distinct namespace.

Pinned OxCaml preserves ordinary polymorphism in this binding. Keep direct
qualification at calls that depend on a `zero_alloc` contract or need to
instantiate a layout-polymorphic external at the use site. Probes with
`Test.expect` and `Sys.opaque_identity` checked those two boundaries.
