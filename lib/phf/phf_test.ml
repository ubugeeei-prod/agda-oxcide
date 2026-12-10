open Test

let built = function
  | Ok table -> table
  | Error (Phf.Duplicate key) -> failf "duplicate key %S" key
  | Error Too_many_keys -> fail "too many keys"
  | Error Key_too_long -> fail "key too long"
  | Error Too_many_key_bytes -> fail "too many key bytes"
  | Error Search_exhausted -> fail "placement search exhausted"

let () =
  describe "agx-phf" @@ fun it ->
  it "should distinguish an empty table from a table with an empty key"
    (fun () ->
      let empty = Phf.build [||] |> built in
      let singleton = Phf.build [| ("", 9) |] |> built in
      equal_int ~expected:0 (Phf.length empty);
      equal_int ~expected:1 (Phf.length singleton);
      expect (Phf.find empty "") |> to_equal None;
      expect (Phf.find_slice singleton "data" ~start:4 ~length:0)
      |> to_equal (Some 9));
  it "should return mapped values from borrowed ranges of arbitrary bytes"
    (fun () ->
      let first = String.make 8 '\000' in
      let second = "\001\000\000\000\000\000\000\128" in
      let values = [| (first, 10); (second, 20); ("λ\255\000", 30) |] in
      let table = Phf.build values |> built in
      Array.iter
        (fun (key, value) ->
          let source = "[[" ^ key ^ "]]" in
          expect
            (Phf.find_slice table source ~start:2 ~length:(String.length key))
          |> to_equal (Some value))
        values);
  it "should reject nonmembers even when every lookup addresses the same slot"
    (fun () ->
      let key = String.make 19 'a' in
      let table = Phf.build_set [| key |] |> built in
      require (Phf.mem table key) "the only key is missing";
      for offset = 0 to String.length key - 1 do
        let different =
          String.init (String.length key) (fun index ->
              if offset = index then 'b' else 'a')
        in
        require
          (not (Phf.mem table different))
          (Printf.sprintf "mismatch at byte %d was accepted" offset)
      done;
      require (not (Phf.mem table (String.sub key 0 18))) "prefix accepted";
      require (not (Phf.mem table (key ^ "a"))) "extension accepted");
  it "should reject signed and overflowing byte ranges" (fun () ->
      let table = Phf.build_set [| "a" |] |> built in
      List.iter
        (fun (start, length) ->
          require
            (not (Phf.mem_slice table "a" ~start ~length))
            (Printf.sprintf "accepted range (%d, %d)" start length))
        [
          (-1, 1);
          (0, -1);
          (1, 1);
          (2, 0);
          (max_int, 1);
          (0, max_int);
          (min_int, min_int);
        ]);
  it "should build a large static map without reordering the input" (fun () ->
      let entries =
        Array.init 8192 (fun index ->
            ( Printf.sprintf "Agda.Builtin.Example.Name-%04d" (8191 - index),
              index ))
      in
      let table = Phf.build entries |> built in
      equal_int ~expected:8192 (Phf.length table);
      Array.iteri
        (fun index (key, value) ->
          equal_int ~expected:index value;
          expect (Phf.find table key) |> to_equal (Some value))
        entries;
      require (not (Phf.mem table "Agda.Builtin.Example.Name-8192")) "false hit");
  it "should reject duplicates independently of their values" (fun () ->
      expect (Phf.build [| ("z", 0); ("same", 1); ("same", 2) |])
      |> to_equal (Error (Phf.Duplicate "same"));
      expect (Phf.build_set [| ""; "z"; "" |])
      |> to_equal (Error (Phf.Duplicate "")));
  it "should enforce input and placement budgets" (fun () ->
      let longest = String.make 4096 'x' in
      let table = Phf.build_set [| longest |] |> built in
      require (Phf.mem table longest) "maximum-size key was lost";
      expect (Phf.build_set [| longest ^ "y" |])
      |> to_equal (Error Phf.Key_too_long);
      expect (Phf.build_set (Array.make 257 longest))
      |> to_equal (Error Phf.Too_many_key_bytes);
      expect (Phf.build_set (Array.make 32_769 "k"))
      |> to_equal (Error Phf.Too_many_keys);
      expect (Phf.build_set ~max_probes:0 [| "one"; "two" |])
      |> to_equal (Error Phf.Search_exhausted);
      require
        (Phf.mem (Phf.build_set ~max_probes:0 [| "one" |] |> built) "one")
        "a singleton did not need a placement probe";
      invalid_argument (fun () -> ignore (Phf.build_set ~max_probes:(-1) [||]));
      invalid_argument (fun () ->
          ignore (Phf.build_set ~max_probes:1_048_577 [||])));
  it "should allocate no heap storage for repeated hits or misses" (fun () ->
      let table =
        Phf.build [| ("first", 1); ("second", 2); ("third", 3) |]
        |> built |> Sys.opaque_identity
      in
      let source = Sys.opaque_identity "prefixsecond-suffix" in
      measure_allocation "PHF borrowed hit and miss" ~iterations:10_000
        ~expected:20_000 (fun () ->
          let mutable checksum = 0 in
          for _ = 1 to 10_000 do
            match Phf.find_slice table source ~start:6 ~length:6 with
            | Some value
              when not (Phf.mem_slice table source ~start:7 ~length:6) ->
                checksum <- checksum + value
            | _ -> ()
          done;
          checksum))
