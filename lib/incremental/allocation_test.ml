open Test_support

let () =
  describe "agx-incremental allocation"
    (let iterations = 100000 in
     [
       it "should ensure that cached queries have no per operation allocation"
         (fun () ->
           let engine = Incremental.create () in
           let input = Incremental.input engine ~equal:Int.equal 42 in
           let query =
             Incremental.derive engine ~equal:Int.equal (fun reader ->
                 Incremental.read reader (Incremental.source input))
           in
           ignore (Incremental.get engine query);
           measure_allocation "incremental_cached_read" ~iterations
             ~expected:(iterations * 42) (fun () ->
               let checksum = ref 0 in
               for _ = 1 to iterations do
                 checksum := !checksum + Incremental.get engine query
               done;
               !checksum));
       it "should ensure that tracked reads have no per operation allocation"
         (fun () ->
           let engine = Incremental.create () in
           let input = Incremental.input engine ~equal:Int.equal 42 in
           let query =
             Incremental.derive engine ~equal:Int.equal (fun reader ->
                 ignore (Incremental.read reader (Incremental.source input));
                 measure_allocation "incremental_tracked_read" ~iterations
                   ~expected:(iterations * 42) (fun () ->
                     let checksum = ref 0 in
                     for _ = 1 to iterations do
                       checksum :=
                         !checksum
                         + Incremental.read reader (Incremental.source input)
                     done;
                     !checksum);
                 42)
           in
           equal_int ~expected:42 (Incremental.get engine query));
     ])
