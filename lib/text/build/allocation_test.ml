open Test_support

let iterations = 100000

let build_reuse_has_no_per_operation_allocation () =
  let build = Build.create ~initial_capacity:64 ~limit:64 in
  measure_allocation "build_capacity_reuse" ~iterations
    ~expected:(iterations * 10) (fun () ->
      let checksum = ref 0 in
      for _ = 1 to iterations do
        Build.clear build;
        Build.append build "identifier";
        checksum := !checksum + Build.length build
      done;
      !checksum)

let () =
  describe "agx-text.build allocation"
    [
      it "should ensure that build reuse has no per operation allocation"
        build_reuse_has_no_per_operation_allocation;
    ]
