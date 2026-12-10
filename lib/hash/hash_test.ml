let describe, equal_int, require = Test.(describe, equal_int, require)

let invalid_argument, measure_allocation =
  Test.(invalid_argument, measure_allocation)

let () =
  describe "hash" @@ fun it ->
  let hash ~seed text =
    Hash.slice ~seed text ~start:0 ~length:(String.length text)
  in
  it "should hash the same bytes at every alignment" (fun () ->
      let source =
        String.init 80 (fun index -> Char.chr (index * 197 land 255))
      in
      for start = 0 to 9 do
        for length = 0 to 56 do
          let expected = hash ~seed:42 (String.sub source start length) in
          equal_int ~expected (Hash.slice ~seed:42 source ~start ~length)
        done
      done);
  it "should distinguish byte order and zero suffixes" (fun () ->
      require (hash ~seed:0 "name" <> hash ~seed:0 "mean") "anagrams collide";
      require
        (hash ~seed:0 "abcdefghabcdefgh" <> hash ~seed:0 "abcdefghgfedcba")
        "different word sequences collide";
      require
        (hash ~seed:0 "\000\000\000\000\000\000\000\000"
        <> hash ~seed:0 "\001\000\000\000\000\000\000\128")
        "bits from opposite ends of an eight-byte load cancelled out";
      require (hash ~seed:0 "a" <> hash ~seed:0 "a\000") "length is missing";
      require (hash ~seed:0 "name" <> hash ~seed:1 "name") "seed is missing");
  it "should reject invalid bounds before loading" (fun () ->
      List.iter
        (fun (start, length) ->
          invalid_argument (fun () ->
              ignore (Hash.slice ~seed:0 "abc" ~start ~length)))
        [ (-1, 1); (0, -1); (4, 0); (1, max_int); (max_int, 1) ];
      equal_int ~expected:(hash ~seed:0 "")
        (Hash.slice ~seed:0 "abc" ~start:3 ~length:0));
  it "should hash slices without per-call heap allocation" (fun () ->
      let iterations = 100000 in
      let source = Sys.opaque_identity "run-time-source\000and a short tail" in
      let hash seed = Hash.slice ~seed source ~start:1 ~length:28 in
      let expected = (hash 0 + hash 1) * (iterations / 2) in
      measure_allocation "hash_slice" ~iterations ~expected (fun () ->
          let mutable total = 0 in
          for index = 0 to iterations - 1 do
            total <- total + hash (index land 1)
          done;
          total))
