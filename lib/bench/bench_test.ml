let describe, expect, to_equal = Test.(describe, expect, to_equal)
let require, equal_int, raises = Test.(require, equal_int, raises)
let invalid_argument = Test.invalid_argument

let () =
  describe "agx-bench" @@ fun it ->
  it "should measure one batch and return its result" (fun () ->
      let calls = ref [] in
      let measured =
        Bench.measure ~iterations:21 (fun iterations ->
            calls := iterations :: !calls;
            Bytes.make (iterations * 32) 'x' |> Sys.opaque_identity)
      in
      expect !calls |> to_equal [ 21 ];
      equal_int ~expected:672 (Bytes.length measured.result);
      require (measured.wall_ns >= 0L) "negative wall time";
      require (measured.cpu_ns >= 0.) "negative CPU time";
      require (measured.allocated_bytes >= 672.) "batch allocation was omitted");
  it "should accept checksums from whole cycles followed by a prefix" (fun () ->
      let check = Bench.check_checksum ~name:"cycle" ~results:[| 3; 5; 7 |] in
      check ~iterations:0 0;
      check ~iterations:1 3;
      check ~iterations:3 15;
      check ~iterations:8 38);
  it "should preserve machine-integer overflow in the checksum" (fun () ->
      Bench.check_checksum ~name:"wrap" ~iterations:4 ~results:[| max_int; 1 |]
        0);
  it "should reject a wrong checksum with both values and the batch name"
    (fun () ->
      let expected = "scan: expected checksum 26, got 25" in
      raises ~expected
        ~matches:(function Failure message -> message = expected | _ -> false)
        (fun () ->
          Bench.check_checksum ~name:"scan" ~iterations:4
            ~results:[| 3; 5; 7; 11 |] 25));
  it "should reject an empty cycle or a negative iteration count" (fun () ->
      invalid_argument (fun () ->
          Bench.check_checksum ~name:"empty" ~iterations:0 ~results:[||] 0);
      invalid_argument (fun () ->
          Bench.check_checksum ~name:"negative" ~iterations:(-1)
            ~results:[| 3 |] 0));
  it "should sample allocations in one batch" (fun () ->
      let calls = ref [] in
      let result, samples =
        Bench.sample_allocations ~sampling_rate:1. ~iterations:64
          (fun iterations ->
            calls := iterations :: !calls;
            Bytes.make iterations 'x' |> Sys.opaque_identity)
      in
      expect !calls |> to_equal [ 64 ];
      equal_int ~expected:64 (Bytes.length result);
      require
        (List.exists
           (function (Bench.Minor, _), count -> count > 0 | _ -> false)
           samples)
        "the batch produced no minor-heap samples");
  it "should release the sampler when a batch raises" (fun () ->
      raises ~expected:"Exit"
        ~matches:(function Exit -> true | _ -> false)
        (fun () ->
          ignore
            (Bench.sample_allocations ~sampling_rate:1. ~iterations:1 (fun _ ->
                 raise Exit)));
      let result, _ =
        Bench.sample_allocations ~sampling_rate:1. ~iterations:1 Fun.id
      in
      equal_int ~expected:1 result)
