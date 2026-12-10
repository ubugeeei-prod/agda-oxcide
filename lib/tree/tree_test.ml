open Test_support

let unwrap = function
  | Some value -> value
  | None -> fail "expected a tree view"

type example = {
  store : Tree.store;
  source : Source.t;
  name : Tree.green;
  unicode : Tree.green;
  children : Tree.green array;
  tree : Tree.green;
}

let example () =
  let store = Tree.create_store ~capacity:128 in
  let source = Source.of_string "a --x\r\nλ" in
  let token kind start length = Tree.token store kind source ~start ~length in
  let name = token Tree.Text 0 1 in
  let space = token Tree.Space 1 1 in
  let comment = token Tree.Comment 2 3 in
  let newline = token Tree.Space 5 2 in
  let unicode = token Tree.Text 7 2 in
  let group = Tree.node store Tree.Group [| comment; newline |] in
  let children = [| name; space; group; unicode |] in
  let tree = Tree.node store Tree.Root children in
  { store; source; name; unicode; children; tree }

let () =
  describe "tree"
    [
      it
        "should ensure that reconstruction preserves bytes and owns child \
         arrays" (fun () ->
          let example = example () in
          example.children.(0) <- example.unicode;
          equal_string
            ~expected:(Source.bytes example.source)
            (Tree.to_string example.tree);
          equal_int
            ~expected:(Source.length example.source)
            (Tree.width example.tree));
      it "should ensure that red views retain origins and query context"
        (fun () ->
          let root = Tree.root (example ()).tree in
          let comment =
            Tree.Query.find_first (Tree.Query.kind_is Tree.Comment) root
            |> unwrap
          in
          equal_int ~expected:2 (Tree.offset comment);
          equal_int ~expected:5 (Tree.end_offset comment);
          require
            (Tree.token_text comment = Some "--x")
            "comment spelling changed";
          equal_int ~expected:2
            (Tree.Query.ancestors (fun count _ -> count + 1) 0 comment);
          equal_int ~expected:7
            (Tree.Query.fold (fun count _ -> count + 1) 0 root);
          let selected =
            Tree.Query.both
              (Tree.Query.kind_is Tree.Comment)
              (Tree.Query.within ~start:2 ~length:3)
          in
          require
            (Option.is_some (Tree.Query.find_first selected root))
            "composed query missed the comment";
          require
            (not (Tree.Query.within ~start:1 ~length:max_int comment))
            "overflowing query range matched");
      it
        "should ensure that every source byte belongs to a half-open leaf range"
        (fun () ->
          let example = example () in
          let root = Tree.root example.tree in
          for position = 0 to Source.length example.source - 1 do
            let leaf = Tree.Query.at_byte position root |> unwrap in
            require
              (Tree.offset leaf <= position && position < Tree.end_offset leaf)
              "the selected leaf does not own the byte"
          done;
          require
            (Tree.Query.at_byte (-1) root = None)
            "a negative byte has an owner";
          require
            (Tree.Query.at_byte (Source.length example.source) root = None)
            "EOF has an owner");
      it "should ensure that green reuse depends on bytes and kind" (fun () ->
          let example = example () in
          let moved = Source.of_string "xxa" in
          same example.name
            (Tree.token example.store Tree.Text moved ~start:2 ~length:1);
          require
            (not
               (Tree.same example.name
                  (Tree.token example.store Tree.Comment moved ~start:2
                     ~length:1)))
            "different kinds shared a green token");
      it "should ensure that repeated green nodes have distinct red offsets"
        (fun () ->
          let example = example () in
          let root =
            Tree.node example.store Tree.Group [| example.name; example.name |]
            |> Tree.root
          in
          equal_int ~expected:0 (Tree.offset (Tree.child root 0 |> unwrap));
          equal_int ~expected:1 (Tree.offset (Tree.child root 1 |> unwrap)));
      it "should ensure that zero-width recovery preserves byte lookup"
        (fun () ->
          let example = example () in
          let empty = Tree.node example.store Tree.Error [||] in
          let tree =
            Tree.node example.store Tree.Root
              [| empty; example.name; empty; example.unicode; empty |]
          in
          equal_string ~expected:"aλ" (Tree.to_string tree);
          for position = 0 to 2 do
            require
              (Option.is_some (Tree.Query.at_byte position (Tree.root tree)))
              "a recovery node obscured a source byte"
          done);
      it
        "should ensure that invalid ranges, capacities, and owners are rejected"
        (fun () ->
          let example = example () in
          List.iter
            (fun (start, length) ->
              invalid_argument (fun () ->
                  ignore
                    (Tree.token example.store Tree.Text example.source ~start
                       ~length)))
            [ (0, 0); (-1, 1); (0, -1); (1, max_int); (max_int, 1) ];
          (* The range check rejects ranges past the source, before reading it. *)
          List.iter
            (fun (start, length) ->
              raises ~expected:"Tree.token: invalid or empty byte range"
                ~matches:(function
                  | Invalid_argument message ->
                      String.equal message
                        "Tree.token: invalid or empty byte range"
                  | _ -> false)
                (fun () ->
                  ignore
                    (Tree.token example.store Tree.Text example.source ~start
                       ~length)))
            [ (1, 9); (3, 7); (9, 1); (10, 1) ];
          invalid_argument (fun () -> ignore (Tree.create_store ~capacity:(-1)));
          let other = Tree.create_store ~capacity:0 in
          invalid_argument (fun () ->
              ignore (Tree.node other Tree.Root [| example.name |])));
      it "should ensure that cache capacity preserves uncached spellings"
        (fun () ->
          let store = Tree.create_store ~capacity:1 in
          for code = 0 to 255 do
            let spelling = String.make 1 (Char.chr code) in
            let token =
              Tree.token store Tree.Text
                (Source.of_string spelling)
                ~start:0 ~length:1
            in
            equal_string ~expected:spelling (Tree.to_string token)
          done;
          equal_int ~expected:1 (Tree.cached_nodes store));
      it "should ensure that 20,000 nested groups avoid the native call stack"
        (fun () ->
          let example = example () in
          let deep = ref example.name in
          for _ = 1 to 20000 do
            deep := Tree.node example.store Tree.Group [| !deep |]
          done;
          let root = Tree.root !deep in
          equal_string ~expected:"a" (Tree.to_string !deep);
          equal_int ~expected:20001
            (Tree.Query.fold (fun count _ -> count + 1) 0 root);
          require
            (Option.is_some (Tree.Query.at_byte 0 root))
            "deep byte lookup failed";
          require
            (Tree.Query.find_first (Tree.Query.kind_is Tree.Comment) root = None)
            "a missing kind matched");
      it "should ensure that missing children have no view" (fun () ->
          let root = Tree.root (example ()).tree in
          List.iter
            (fun index ->
              require
                (Tree.child root index = None)
                "an invalid child index has a view")
            [ -1; 4; max_int ]);
      (* Byte lookup ends at a leaf, searches stop at the first match in preorder,
   and range predicates include exactly the nodes inside their range. *)
      it "should ensure that queries reach leaves and stop at the first match"
        (fun () ->
          let example = example () in
          let root = Tree.root example.tree in
          for position = 0 to Source.length example.source - 1 do
            let leaf = Tree.Query.at_byte position root |> unwrap in
            equal_int ~expected:0 (Tree.child_count leaf);
            require
              (Option.is_some (Tree.token_text leaf))
              "byte lookup stopped above a leaf"
          done;
          let first_text =
            Tree.Query.find_first (Tree.Query.kind_is Tree.Text) root |> unwrap
          in
          equal_int ~expected:0 (Tree.offset first_text);
          let comment =
            Tree.Query.find_first (Tree.Query.kind_is Tree.Comment) root
            |> unwrap
          in
          let within start length = Tree.Query.within ~start ~length comment in
          require (within 2 3) "the exact range";
          require (within 0 5) "a range from the first byte";
          require
            (within 2 (max_int - 2))
            "the widest range that does not overflow";
          require (not (within 3 2)) "a range that starts inside the node";
          require (not (within 2 2)) "a range that ends inside the node";
          let empty = Tree.root (Tree.node example.store Tree.Error [||]) in
          require
            (Tree.Query.within ~start:0 ~length:0 empty)
            "an empty range holds an empty node";
          require
            (Tree.Query.find_first
               (Tree.Query.both
                  (Tree.Query.kind_is Tree.Comment)
                  (Tree.Query.within ~start:0 ~length:2))
               root
            = None)
            "both matched with only one of its predicates");
      (* Interior nodes are shared by kind and children; a token is never a node. *)
      it "should ensure that interior nodes are shared by kind and children"
        (fun () ->
          let example = example () in
          require
            (Tree.same example.tree
               (Tree.node example.store Tree.Root (Array.copy example.children)))
            "equal interior nodes were not shared";
          require
            (not
               (Tree.same
                  (Tree.node example.store Tree.Group [| example.unicode |])
                  (Tree.node example.store Tree.Group
                     [| example.name; example.name |])))
            "nodes of equal width but different children were shared";
          require
            (not
               (Tree.same example.name
                  (Tree.node example.store Tree.Text [| example.name |])))
            "a token and a node of its kind and width were shared");
    ]
