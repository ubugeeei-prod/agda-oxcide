open Test

let built = function
  | Ok table -> table
  | Error (Static_map.Duplicate key) -> failf "duplicate key %S" key
  | Error Too_many_keys -> fail "too many keys"
  | Error Key_too_long -> fail "key too long"
  | Error Too_many_key_bytes -> fail "too many key bytes"
  | Error Search_exhausted -> fail "placement search exhausted"

let () =
  describe "agx-static-map" @@ fun it ->
  it "should distinguish an empty table from a table with an empty key"
    (fun () ->
      let empty = Static_map.build [||] |> built in
      let singleton = Static_map.build [| ("", 9) |] |> built in
      equal_int ~expected:0 (Static_map.length empty);
      equal_int ~expected:1 (Static_map.length singleton);
      expect (Static_map.find empty "") |> to_equal None;
      expect (Static_map.find_slice singleton "data" ~start:4 ~length:0)
      |> to_equal (Some 9));
  it "should return mapped values from borrowed ranges of arbitrary bytes"
    (fun () ->
      let first = String.make 8 '\000' in
      let second = "\001\000\000\000\000\000\000\128" in
      let values = [| (first, 10); (second, 20); ("λ\255\000", 30) |] in
      let table = Static_map.build values |> built in
      Array.iter
        (fun (key, value) ->
          let source = "[[" ^ key ^ "]]" in
          expect
            (Static_map.find_slice table source ~start:2
               ~length:(String.length key))
          |> to_equal (Some value))
        values);
  it "should reject nonmembers even when every lookup addresses the same slot"
    (fun () ->
      let key = String.make 19 'a' in
      let table = Static_map.build_set [| key |] |> built in
      require (Static_map.mem table key) "the only key is missing";
      for offset = 0 to String.length key - 1 do
        let different =
          String.init (String.length key) (fun index ->
              if offset = index then 'b' else 'a')
        in
        require
          (not (Static_map.mem table different))
          (Printf.sprintf "mismatch at byte %d was accepted" offset)
      done;
      require
        (not (Static_map.mem table (String.sub key 0 18)))
        "prefix accepted";
      require (not (Static_map.mem table (key ^ "a"))) "extension accepted");
  it "should reject signed and overflowing byte ranges" (fun () ->
      let table = Static_map.build_set [| "a" |] |> built in
      List.iter
        (fun (start, length) ->
          require
            (not (Static_map.mem_slice table "a" ~start ~length))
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
      let table = Static_map.build entries |> built in
      equal_int ~expected:8192 (Static_map.length table);
      Array.iteri
        (fun index (key, value) ->
          equal_int ~expected:index value;
          expect (Static_map.find table key) |> to_equal (Some value))
        entries;
      require
        (not (Static_map.mem table "Agda.Builtin.Example.Name-8192"))
        "false hit");
  it "should reject duplicates independently of their values" (fun () ->
      expect (Static_map.build [| ("z", 0); ("same", 1); ("same", 2) |])
      |> to_equal (Error (Static_map.Duplicate "same"));
      expect (Static_map.build_set [| ""; "z"; "" |])
      |> to_equal (Error (Static_map.Duplicate "")));
  it "should enforce input and placement budgets" (fun () ->
      let longest = String.make 4096 'x' in
      let table = Static_map.build_set [| longest |] |> built in
      require (Static_map.mem table longest) "maximum-size key was lost";
      expect (Static_map.build_set [| longest ^ "y" |])
      |> to_equal (Error Static_map.Key_too_long);
      expect (Static_map.build_set (Array.make 257 longest))
      |> to_equal (Error Static_map.Too_many_key_bytes);
      expect (Static_map.build_set (Array.make 32_769 "k"))
      |> to_equal (Error Static_map.Too_many_keys);
      expect (Static_map.build_set ~max_probes:0 [| "one"; "two" |])
      |> to_equal (Error Static_map.Search_exhausted);
      require
        (Static_map.mem
           (Static_map.build_set ~max_probes:0 [| "one" |] |> built)
           "one")
        "a singleton did not need a placement probe";
      invalid_argument (fun () ->
          ignore (Static_map.build_set ~max_probes:(-1) [||]));
      invalid_argument (fun () ->
          ignore (Static_map.build_set ~max_probes:1_048_577 [||])));
  it "should allocate no heap storage for repeated hits or misses" (fun () ->
      let table =
        Static_map.build [| ("first", 1); ("second", 2); ("third", 3) |]
        |> built |> Sys.opaque_identity
      in
      let source = Sys.opaque_identity "prefixsecond-suffix" in
      measure_allocation "PHF borrowed hit and miss" ~iterations:10_000
        ~expected:20_000 (fun () ->
          let mutable checksum = 0 in
          for _ = 1 to 10_000 do
            match Static_map.find_slice table source ~start:6 ~length:6 with
            | Some value
              when not (Static_map.mem_slice table source ~start:7 ~length:6) ->
                checksum <- checksum + value
            | _ -> ()
          done;
          checksum))
