# Read code from purpose to detail

Start with the operation or behavior that brought the reader to the file. An
interface presents the main operation before supporting operations. A test file
opens with its suite and presents each behavior and its assertions together.

```ocaml
open Test_support

let () =
  describe "parallel"
    [
      it "should keep the caller's input order" (fun () ->
          let input = [ 3; 1; 2 ] in
          expect (Parallel.map succ input) |> to_equal [ 4; 2; 3 ]);
    ]
```

Setup for one case belongs in that case. A fixture shared by several cases can
sit before the cases when its definition is needed to read them. Keep large
reference models and fixture builders where they can be read independently.

Follow the language's definition order and preserve the compiler's visibility
into hot paths. Modules, closures, and mutual recursion must serve a semantic
or performance purpose. A layout change should preserve the case names, order,
assertions, and measured operation boundaries.
