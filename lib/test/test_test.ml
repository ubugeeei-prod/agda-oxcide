let describe, assert_eq = Test.(describe, assert_eq)
let same, require, equal_int = Test.(same, require, equal_int)
let equal_string, raises = Test.(equal_string, raises)
let invalid_argument = Test.invalid_argument
let measure_allocation, fail = Test.(measure_allocation, fail)

let () =
  describe "test" @@ fun it ->
  let is_assertion = function Test.Assertion_failed _ -> true | _ -> false in
  it "should accept matching values" (fun () ->
      assert_eq ~show:string_of_int ~expected:42 42;
      assert_eq ~show:(Printf.sprintf "%S") ~expected:"λ\000" "λ\000";
      let value = ref 1 in
      same value value);
  it "should reject mismatched values" (fun () ->
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          assert_eq ~expected:[ 1; 3 ] [ 1; 2 ]);
      raises ~expected:"rendered mismatch"
        ~matches:(function
          | Test.Assertion_failed "expected 1, got 2" -> true | _ -> false)
        (fun () -> assert_eq ~show:string_of_int ~expected:1 2);
      raises ~expected:"distinct identity" ~matches:is_assertion (fun () ->
          same (ref 1) (ref 1));
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          equal_int ~expected:1 2);
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          equal_string ~expected:"left" "right"));
  it "should find a fragment anywhere in a text" (fun () ->
      assert_eq ~expected:true (Test.contains "ready: λ\000" "λ\000");
      assert_eq ~expected:true (Test.contains "ready" "");
      assert_eq ~expected:true (Test.contains "ready" "ready");
      assert_eq ~expected:false (Test.contains "ready" "ry");
      assert_eq ~expected:false (Test.contains "ready" "ready!");
      assert_eq ~expected:false (Test.contains "" "r"));
  it "should reject unexpected exceptions" (fun () ->
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          invalid_argument (fun () -> raise Not_found)));
  it "should reject successful operations when failure is expected" (fun () ->
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          invalid_argument (fun () -> ())));
  it "should retain the group and behavior in failure diagnostics" (fun () ->
      raises ~expected:"named suite failure"
        ~matches:(function
          | Failure message ->
              String.starts_with
                ~prefix:"example / should handle named failure:" message
          | _ -> false)
        (fun () ->
          describe "example" @@ fun it ->
          it "should handle named failure" (fun () -> fail "details")));
  it "should preserve allocation and result failures" (fun () ->
      measure_allocation "empty" ~iterations:100000 ~expected:0 (fun () -> 0);
      raises ~expected:"checksum failure" ~matches:is_assertion (fun () ->
          measure_allocation "wrong checksum" ~iterations:100000 ~expected:1
            (fun () -> 0));
      let retained = ref "" in
      raises ~expected:"allocation failure" ~matches:is_assertion (fun () ->
          measure_allocation "retained allocation" ~iterations:100000
            ~expected:0 (fun () ->
              retained := String.make 1024 'x';
              0));
      equal_int ~expected:1024 (String.length !retained));
  it "should require a behavioral description" (fun () ->
      let ran = ref false in
      invalid_argument (fun () ->
          describe "invalid registration" @@ fun it ->
          it "should have a valid name" (fun () -> ran := true);
          it "unnamed" (fun () -> ()));
      require (not !ran) "ran a case before the suite was fully registered");
  it "should compare matching values without allocation" (fun () ->
      measure_allocation "assert_eq" ~iterations:100000 ~expected:100000
        (fun () ->
          let count = ref 0 in
          for i = 1 to 100000 do
            Test.assert_eq ~expected:i (Sys.opaque_identity i);
            incr count
          done;
          !count));
  it "should register before running and stop at the first failure" (fun () ->
      let trace = ref [] in
      let record step = trace := step :: !trace in
      raises ~expected:"the second case to fail"
        ~matches:(function
          | Failure message ->
              String.starts_with ~prefix:"ordered / should fail:" message
          | _ -> false)
        (fun () ->
          describe "ordered" @@ fun it ->
          it "should run first" (fun () ->
              record "first";
              invalid_argument (fun () -> it "should register too late" ignore));
          record "setup";
          it "should fail" (fun () ->
              record "second";
              fail "second case failed");
          it "should never run" (fun () -> record "third"));
      assert_eq ~expected:[ "setup"; "first"; "second" ] (List.rev !trace))
