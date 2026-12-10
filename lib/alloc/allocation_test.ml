open Test_support

let () =
  describe "agx-alloc allocation"
    (let iterations = 100000 in
     [
       it "should ensure that alloc handles have no per operation allocation"
         (fun () ->
           let arena = Alloc.create ~capacity:64 in
           measure_allocation "unboxed_alloc_handle" ~iterations
             ~expected:(iterations * 8) (fun () ->
               let checksum = ref 0 in
               for _ = 1 to iterations do
                 Alloc.reset arena;
                 let allocation = Alloc.alloc arena ~size:8 ~alignment:8 in
                 checksum := !checksum + allocation.#length
               done;
               !checksum));
     ])
