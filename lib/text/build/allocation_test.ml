open Test_support

let () =
  describe "agx-text.build allocation"
    (let iterations = 100000 in
     [
       it "should ensure that build reuse has no per operation allocation"
         (fun () ->
           let build = Build.create ~initial_capacity:64 ~limit:64 in
           measure_allocation "build_capacity_reuse" ~iterations
             ~expected:(iterations * 10) (fun () ->
               let checksum = ref 0 in
               for _ = 1 to iterations do
                 Build.clear build;
                 Build.append build "identifier";
                 checksum := !checksum + Build.length build
               done;
               !checksum));
     ])
