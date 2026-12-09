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

let () =
  run "agx-text.intern allocation"
    [
      case "intern hits have no per operation allocation"
        intern_hits_have_no_per_operation_allocation;
    ]
