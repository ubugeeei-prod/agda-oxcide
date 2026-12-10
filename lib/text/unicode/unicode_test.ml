let describe, assert_eq, equal_int = Test.(describe, assert_eq, equal_int)
let equal_string = Test.equal_string

let () =
  describe "unicode" @@ fun it ->
  it "should match the pinned character reference for every code point"
    (fun () ->
      let count = 0x110000 in
      let sample = Bytes.create (9 * count) in
      for scalar = 0 to count - 1 do
        let flag predicate mask = if predicate scalar then mask else 0 in
        let flags =
          flag Unicode.is_lower 1 lor flag Unicode.is_alpha 2
          lor flag Unicode.is_print 4 lor flag Unicode.is_space 8
        in
        let offset = 9 * scalar in
        Bytes.set_uint8 sample offset flags;
        Bytes.set_int32_le sample (offset + 1)
          (Int32.of_int (Unicode.to_upper scalar));
        Bytes.set_int32_le sample (offset + 5)
          (Int32.of_int (Unicode.to_lower scalar))
      done;
      equal_string ~expected:"cd6d7d48e713fede15a34946c038e956"
        (Digest.to_hex (Digest.bytes sample)));
  it "should handle integers outside Unicode" (fun () ->
      List.iter
        (fun scalar ->
          assert_eq ~expected:false (Unicode.is_alpha scalar);
          assert_eq ~expected:false (Unicode.is_print scalar);
          equal_int ~expected:scalar (Unicode.to_lower scalar);
          equal_int ~expected:scalar (Unicode.to_upper scalar))
        [ -1; 0x110000; max_int ])
