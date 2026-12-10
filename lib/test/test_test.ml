let describe, expect, to_equal = Test.(describe, expect, to_equal)
let to_be, require, equal_int = Test.(to_be, require, equal_int)
let equal_string, raises = Test.(equal_string, raises)
let invalid_argument = Test.invalid_argument
let measure_allocation, fail = Test.(measure_allocation, fail)

let () =
  describe "test" @@ fun it ->
  let is_assertion = function Test.Assertion_failed _ -> true | _ -> false in
  it "should accept matching values" (fun () ->
      expect 42 |> to_equal ~show:string_of_int 42;
      expect "λ\000" |> to_equal ~show:(Printf.sprintf "%S") "λ\000";
      let value = ref 1 in
      expect value |> to_be value);
  it "should reject mismatched values" (fun () ->
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          expect [ 1; 2 ] |> to_equal [ 1; 3 ]);
      raises ~expected:"rendered mismatch"
        ~matches:(function
          | Test.Assertion_failed "expected 1, got 2" -> true | _ -> false)
        (fun () -> expect 2 |> to_equal ~show:string_of_int 1);
      raises ~expected:"distinct identity" ~matches:is_assertion (fun () ->
          expect (ref 1) |> to_be (ref 1));
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          equal_int ~expected:1 2);
      raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
          equal_string ~expected:"left" "right"));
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
  it "should construct expectations without allocation" (fun () ->
      measure_allocation "expect" ~iterations:100000 ~expected:100000 (fun () ->
          let count = ref 0 in
          for i = 1 to 100000 do
            expect (Sys.opaque_identity i) |> to_equal i;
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
      expect (List.rev !trace) |> to_equal [ "setup"; "first"; "second" ])
