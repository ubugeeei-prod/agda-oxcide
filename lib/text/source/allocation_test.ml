open Test_support

let iterations = 100000

(* Keep calls observable while measuring the callee, rather than a constant
   expression that the compiler can remove from the measurement loop. *)
let[@inline never] compare_sources left right =
  Source.equal_slice left ~start:0 right ~other_start:0 ~length:32

let source_comparison_has_no_per_operation_allocation () =
  let left = Source.of_string (String.make 32 'x') in
  let right = Source.of_string (String.make 32 'x') in
  measure_allocation "source_slice_comparison" ~iterations ~expected:iterations
    (fun () ->
      let checksum = ref 0 in
      for _ = 1 to iterations do
        if compare_sources left right then incr checksum
      done;
      !checksum)

let () =
  describe "agx-text.source allocation"
    [
      it "should ensure that source comparison has no per operation allocation"
        source_comparison_has_no_per_operation_allocation;
    ]
