let describe, assert_eq, equal_int = Test.(describe, assert_eq, equal_int)
let equal_string = Test.equal_string

let () =
  describe "unicode" @@ fun it ->
  it "should apply Unicode simple case and use the pinned whitespace rules"
    (fun () ->
      equal_int ~expected:0x03c3 (Unicode.to_lower 0x03a3);
      equal_int ~expected:0x03a3 (Unicode.to_upper 0x03c3);
      assert_eq ~expected:true (Unicode.is_space 0xa0);
      assert_eq ~expected:false (Unicode.is_space 0x2028);
      equal_string ~expected:"ESC" (Iarray.get Unicode.ascii_control_names 27));
  it "should handle integers outside Unicode" (fun () ->
      List.iter
        (fun scalar ->
          assert_eq ~expected:false (Unicode.is_alpha scalar);
          assert_eq ~expected:false (Unicode.is_print scalar);
          equal_int ~expected:scalar (Unicode.to_lower scalar);
          equal_int ~expected:scalar (Unicode.to_upper scalar))
        [ -1; 0x110000; max_int ])
