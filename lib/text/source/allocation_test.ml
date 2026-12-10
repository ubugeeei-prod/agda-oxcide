open Test_support

let () =
  describe "agx-text.source allocation"
    (let iterations = 100000 in
     (* Keep calls observable so the compiler cannot fold away the measured work. *)
     let[@inline never] compare_sources left right =
       Source.equal_slice left ~start:0 right ~other_start:0 ~length:32
     in
     [
       it "should ensure that source comparison has no per operation allocation"
         (fun () ->
           let left = Source.of_string (String.make 32 'x') in
           let right = Source.of_string (String.make 32 'x') in
           measure_allocation "source_slice_comparison" ~iterations
             ~expected:iterations (fun () ->
               let checksum = ref 0 in
               for _ = 1 to iterations do
                 if compare_sources left right then incr checksum
               done;
               !checksum));
     ])
