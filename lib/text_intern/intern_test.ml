let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, same, raises = Test.(equal_string, same, raises)
let invalid_argument = Test.invalid_argument

let () =
  describe "intern" @@ fun it ->
  let intern table spelling =
    Intern.intern table
      (Source.of_string spelling)
      ~start:0 ~length:(String.length spelling)
  in

  let resource_exhausted expected exercise =
    raises ~expected:"the configured intern resource limit"
      ~matches:(function
        | Intern.Resource_exhausted actual -> actual = expected | _ -> false)
      exercise
  in

  let[@inline never] intern_small_view table weak =
    let parent = String.make 1048576 'x' in
    Weak.set weak 0 (Some parent);
    let value = Text.of_string parent in
    Intern.intern_text table (Text.slice value ~byte_start:31 ~byte_length:3)
  in
  it "should ensure that equal spellings share one symbol" (fun () ->
      let table = Intern.create ~capacity:512 in
      let source = Source.of_string "xxλ\000\255yy" in
      let first = Intern.intern table source ~start:2 ~length:4 in
      same first (intern table "λ\000\255");
      equal_string ~expected:"λ\000\255" (Intern.spelling table first);
      equal_int ~expected:1 (Intern.length table);
      equal_int ~expected:4 (Intern.retained_bytes table));
  it "should ensure that all byte values retain their spelling" (fun () ->
      let table = Intern.create ~capacity:512 in
      let symbols =
        Array.init 256 (fun byte ->
            let spelling = String.make 1 (Char.chr byte) in
            let symbol = intern table spelling in
            equal_string ~expected:spelling (Intern.spelling table symbol);
            same symbol (intern table spelling);
            symbol)
      in
      Array.iteri
        (fun byte symbol ->
          same symbol (intern table (String.make 1 (Char.chr byte))))
        symbols;
      equal_int ~expected:256 (Intern.length table);
      equal_int ~expected:256 (Intern.retained_bytes table));
  it "should ensure that capacity failures preserve existing symbols" (fun () ->
      let table = Intern.create ~capacity:1 in
      let empty = intern table "" in
      raises ~expected:"Capacity_exhausted"
        ~matches:(function Intern.Capacity_exhausted -> true | _ -> false)
        (fun () -> ignore (intern table "x"));
      same empty (Intern.intern table (Source.of_string "x") ~start:1 ~length:0);
      equal_int ~expected:1 (Intern.length table);
      equal_int ~expected:0 (Intern.retained_bytes table));
  it "should ensure that byte budgets count only new spellings" (fun () ->
      let table =
        Intern.create_with_limits ~seed:0 ~capacity:8 ~max_bytes:3 ~max_length:8
          ~max_bucket_length:8
      in
      let original = intern table "abc" in
      resource_exhausted Intern.Retained_bytes (fun () ->
          ignore (intern table "d"));
      same original (intern table "abc");
      ignore (intern table "");
      equal_int ~expected:2 (Intern.length table);
      equal_int ~expected:3 (Intern.retained_bytes table);
      equal_string ~expected:"abc" (Intern.spelling table original));
  it "should ensure that spelling limits precede insertion" (fun () ->
      let table =
        Intern.create_with_limits ~seed:0 ~capacity:8 ~max_bytes:64
          ~max_length:3 ~max_bucket_length:8
      in
      let original = intern table "abc" in
      resource_exhausted Intern.Spelling_bytes (fun () ->
          ignore (intern table "abcd"));
      same original (intern table "abc");
      equal_int ~expected:1 (Intern.length table);
      equal_int ~expected:3 (Intern.retained_bytes table));
  it "should ensure that collision failures preserve the table" (fun () ->
      let seed = 42 in
      let table =
        Intern.create_with_limits ~seed ~capacity:4 ~max_bytes:64 ~max_length:8
          ~max_bucket_length:1
      in
      let original = intern table "a" in
      let bucket spelling =
        Hash.slice ~seed spelling ~start:0 ~length:1 land 1
      in
      let spellings =
        List.init 256 (fun byte -> String.make 1 (Char.chr byte))
      in
      let collision =
        List.find
          (fun spelling -> spelling <> "a" && bucket spelling = bucket "a")
          spellings
      in
      let vacant =
        List.find (fun spelling -> bucket spelling <> bucket "a") spellings
      in
      resource_exhausted Intern.Collision_chain (fun () ->
          ignore (intern table collision));
      same original (intern table "a");
      equal_int ~expected:1 (Intern.length table);
      equal_int ~expected:1 (Intern.retained_bytes table);
      equal_string ~expected:vacant
        (Intern.spelling table (intern table vacant));
      same original (intern table "a"));
  it "should keep each hash's old bucket when the table doubles" (fun () ->
      (* Conformance with `mask-mask` in intern.agda, which discharges the
         `split` parameter of `Growth`: masking the new bucket index to the
         old size gives the old index. *)
      let words =
        [ 0; 1; -1; 2; -2; min_int; max_int; 0x5555_5555_5555_5555 ]
        @ List.init 63 (fun shift -> 1 lsl shift)
        @ List.init 63 (fun shift -> -1 lsl shift)
      in
      for width = 0 to Sys.int_size - 3 do
        let size = 1 lsl width in
        List.iter
          (fun hash ->
            equal_int
              ~expected:(hash land (size - 1))
              (hash land ((2 * size) - 1) land (size - 1)))
          words
      done);
  it "should ensure that zero limits have explicit meaning" (fun () ->
      let table =
        Intern.create_with_limits ~seed:0 ~capacity:1 ~max_bytes:0 ~max_length:0
          ~max_bucket_length:1
      in
      let empty = intern table "" in
      same empty (intern table "");
      resource_exhausted Intern.Spelling_bytes (fun () ->
          ignore (intern table "x"));
      let no_chains =
        Intern.create_with_limits ~seed:0 ~capacity:1 ~max_bytes:1 ~max_length:1
          ~max_bucket_length:0
      in
      resource_exhausted Intern.Collision_chain (fun () ->
          ignore (intern no_chains ""));
      equal_int ~expected:0 (Intern.length no_chains);
      equal_int ~expected:0 (Intern.retained_bytes no_chains);
      (* A capacity of zero is a store that holds nothing. *)
      let none = Intern.create ~capacity:0 in
      raises ~expected:"Capacity_exhausted"
        ~matches:(function Intern.Capacity_exhausted -> true | _ -> false)
        (fun () -> ignore (intern none "a"));
      equal_int ~expected:0 (Intern.length none));
  it "should ensure that the default spelling limit is enforced" (fun () ->
      let table = Intern.create ~capacity:1 in
      let oversized = String.make ((1024 * 1024) + 1) 'x' in
      resource_exhausted Intern.Spelling_bytes (fun () ->
          ignore (intern table oversized));
      equal_int ~expected:0 (Intern.length table);
      equal_int ~expected:0 (Intern.retained_bytes table));
  it "should ensure that owners, ranges, and limits are checked" (fun () ->
      let table = Intern.create ~capacity:1 in
      let foreign = intern (Intern.create ~capacity:1) "x" in
      invalid_argument (fun () -> ignore (Intern.spelling table foreign));
      List.iter
        (fun (start, length) ->
          (* The range check rejects it, before any byte is read. *)
          raises ~expected:"Intern: invalid byte range"
            ~matches:(function
              | Invalid_argument message ->
                  String.equal message "Intern: invalid byte range"
              | _ -> false)
            (fun () ->
              ignore
                (Intern.intern table (Source.of_string "abc") ~start ~length)))
        [ (-1, 1); (0, -1); (max_int, 0); (1, max_int); (1, 3); (3, 1) ];
      List.iter
        (fun (capacity, max_bytes, max_length, max_bucket_length) ->
          invalid_argument (fun () ->
              ignore
                (Intern.create_with_limits ~seed:0 ~capacity ~max_bytes
                   ~max_length ~max_bucket_length)))
        [ (-1, 0, 0, 0); (0, -1, 0, 0); (0, 0, -1, 0); (0, 0, 0, -1) ];
      invalid_argument (fun () -> ignore (Intern.create ~capacity:(-1))));
  it "should ensure that large accounting limits do not overflow" (fun () ->
      let table =
        Intern.create_with_limits ~seed:0 ~capacity:max_int ~max_bytes:max_int
          ~max_length:max_int ~max_bucket_length:max_int
      in
      let original = intern table "abc" in
      same original (intern table "abc");
      equal_int ~expected:3 (Intern.retained_bytes table));
  it "should ensure that dense identities are canonical and owner-scoped"
    (fun () ->
      let table = Intern.create ~capacity:3 in
      let first = intern table "first" in
      let second = intern table "second" in
      equal_int ~expected:0 (Intern.index table first);
      equal_int ~expected:1 (Intern.index table second);
      equal_int ~expected:0 (Intern.index table (intern table "first"));
      invalid_argument (fun () ->
          ignore (Intern.index (Intern.create ~capacity:1) first)));
  it "should ensure that lookup misses do not consume capacity or identity"
    (fun () ->
      let table = Intern.create ~capacity:1 in
      let lookup text =
        Intern.lookup table (Source.of_string text) ~start:0
          ~length:(String.length text)
      in
      for _ = 1 to 100 do
        require (lookup "missing" = None) "a missing spelling was invented"
      done;
      equal_int ~expected:0 (Intern.length table);
      equal_int ~expected:0 (Intern.retained_bytes table);
      let symbol = intern table "present" in
      same symbol (Option.get (lookup "present"));
      require (lookup "missing" = None) "a full table inserted a miss";
      equal_int ~expected:0 (Intern.index table symbol));
  it "should ensure that validated views preserve ownership and spelling"
    (fun () ->
      let table = Intern.create ~capacity:3 in
      let weak = Weak.create 1 in
      let symbol = intern_small_view table weak in
      Gc.full_major ();
      require
        (not (Weak.check weak 0))
        "interning retained the view's large parent";
      equal_string ~expected:"xxx" (Intern.spelling table symbol);
      let store value =
        let value = Text.of_string value in
        Intern.intern_text table
          (Text.slice value ~byte_start:0 ~byte_length:(Text.byte_length value))
      in
      let composed = store "é" in
      same composed (store "é");
      require
        (not (Intern.same composed (store "é")))
        "interning silently normalized Unicode")
