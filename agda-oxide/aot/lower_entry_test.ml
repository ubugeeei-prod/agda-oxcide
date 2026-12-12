let describe, assert_eq = Test.(describe, assert_eq)

let () =
  describe "lower_entry" @@ fun it ->
  it "should emit and dump the entry built in its first block" (fun () ->
      let native, block = Lower_entry.create () in
      Cranelift.return block (Cranelift.iconst block 42);
      assert_eq ~expected:42L
        (Object_runner_test.run
           (Result.get_ok (Lower_entry.object_code native)));
      assert_eq ~expected:true (Result.is_ok (Lower_entry.dump native)));
  it "should report a Cranelift failure as its message" (fun () ->
      let native, _ = Lower_entry.create () in
      assert_eq ~expected:true
        (Result.is_error (Lower_entry.object_code native)))
