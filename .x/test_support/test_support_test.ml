open Test_support

let is_assertion = function Assertion_failed _ -> true | _ -> false

let matching_values_succeed () =
  expect 42 |> to_equal ~show:string_of_int 42;
  expect "λ\000" |> to_equal ~show:(Printf.sprintf "%S") "λ\000";
  let value = ref 1 in
  expect value |> to_be value

let mismatches_are_assertion_failures () =
  raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
      expect [ 1; 2 ] |> to_equal [ 1; 3 ]);
  raises ~expected:"rendered mismatch"
    ~matches:(function
      | Assertion_failed "expected 1, got 2" -> true | _ -> false)
    (fun () -> expect 2 |> to_equal ~show:string_of_int 1);
  raises ~expected:"distinct identity" ~matches:is_assertion (fun () ->
      expect (ref 1) |> to_be (ref 1));
  raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
      equal_int ~expected:1 2);
  raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
      equal_string ~expected:"left" "right")

let wrong_exceptions_do_not_pass () =
  raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
      invalid_argument (fun () -> raise Not_found))

let successful_operations_do_not_count_as_rejections () =
  raises ~expected:"Assertion_failed" ~matches:is_assertion (fun () ->
      invalid_argument (fun () -> ()))

let failures_retain_the_case_name () =
  let exercise () =
    describe "example"
      [ it "should handle named failure" (fun () -> fail "details") ]
  in
  raises ~expected:"named suite failure"
    ~matches:(function
      | Failure message ->
          String.starts_with ~prefix:"example / should handle named failure:"
            message
      | _ -> false)
    exercise

let allocation_checks_preserve_result_and_budget_failures () =
  measure_allocation "empty" ~iterations:100000 ~expected:0 (fun () -> 0);
  raises ~expected:"checksum failure" ~matches:is_assertion (fun () ->
      measure_allocation "wrong checksum" ~iterations:100000 ~expected:1
        (fun () -> 0));
  let retained = ref "" in
  raises ~expected:"allocation failure" ~matches:is_assertion (fun () ->
      measure_allocation "retained allocation" ~iterations:100000 ~expected:0
        (fun () ->
          retained := String.make 1024 'x';
          0));
  equal_int ~expected:1024 (String.length !retained)

let () =
  describe "test_support"
    [
      it "should accept matching values" matching_values_succeed;
      it "should reject mismatched values" mismatches_are_assertion_failures;
      it "should reject unexpected exceptions" wrong_exceptions_do_not_pass;
      it "should reject successful operations when failure is expected"
        successful_operations_do_not_count_as_rejections;
      it "should retain the group and behavior in failure diagnostics"
        failures_retain_the_case_name;
      it "should preserve allocation and result failures"
        allocation_checks_preserve_result_and_budget_failures;
      it "should require a behavioral description" (fun () ->
          invalid_argument (fun () -> ignore (it "unnamed" (fun () -> ()))));
      it "should construct expectations without allocation" (fun () ->
          measure_allocation "expect" ~iterations:100000 ~expected:100000
            (fun () ->
              let count = ref 0 in
              for i = 1 to 100000 do
                expect (Sys.opaque_identity i) |> to_equal i;
                incr count
              done;
              !count));
    ]
