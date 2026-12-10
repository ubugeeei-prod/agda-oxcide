open Test_support

let iterations = 100000

let intern_hits_have_no_per_operation_allocation () =
  let intern = Intern.create ~capacity:1 in
  let text = Source.of_string "identifier" in
  let expected = Intern.intern intern text ~start:0 ~length:10 in
  measure_allocation "intern_hit" ~iterations ~expected:iterations (fun () ->
      let checksum = ref 0 in
      for _ = 1 to iterations do
        let found = Intern.intern intern text ~start:0 ~length:10 in
        if Intern.same found expected then incr checksum
      done;
      !checksum)

let typed_views_have_no_per_operation_allocation () =
  let table = Intern.create ~capacity:1 in
  let text = Text.of_string "identifier" in
  let view = Text.slice text ~byte_start:0 ~byte_length:10 in
  let expected = Intern.intern_text table view in
  measure_allocation "validated_utf8_intern_hit" ~iterations
    ~expected:iterations (fun () ->
      let checksum = ref 0 in
      for _ = 1 to iterations do
        if Intern.same expected (Intern.intern_text table view) then
          incr checksum
      done;
      !checksum)

let () =
  describe "agx-text.intern allocation"
    [
      it "should ensure that intern hits have no per operation allocation"
        intern_hits_have_no_per_operation_allocation;
      it "should ensure that typed views have no per operation allocation"
        typed_views_have_no_per_operation_allocation;
    ]
