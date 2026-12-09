open Test_support

let chunked_appends_preserve_published_strings () =
  for initial_capacity = 0 to 16 do
    let build = Build.create ~initial_capacity ~limit:1024 in
    let reference = ref "" in
    List.iter
      (fun part ->
        let published = Build.contents build in
        Build.append build part;
        equal_string ~expected:!reference published;
        reference := !reference ^ part;
        equal_string ~expected:!reference (Build.contents build);
        equal_int ~expected:(String.length !reference) (Build.length build))
      [ ""; "a"; "\000"; "λ"; "\255"; String.make 200 'x' ];
    equal_string ~expected:!reference (Build.contents build)
  done

let clear_retains_capacity_for_reuse () =
  let build = Build.create ~initial_capacity:16 ~limit:64 in
  Build.append build "previous";
  let capacity = Build.capacity build in
  Build.clear build;
  equal_int ~expected:0 (Build.length build);
  equal_int ~expected:capacity (Build.capacity build);
  Build.append_slice build "01234" ~start:1 ~length:3;
  equal_string ~expected:"123" (Build.contents build)

let invalid_slices_leave_contents_unchanged () =
  let build = Build.create ~initial_capacity:0 ~limit:64 in
  Build.append build "original";
  List.iter
    (fun (start, length) ->
      invalid_argument (fun () -> Build.append_slice build "abc" ~start ~length);
      equal_string ~expected:"original" (Build.contents build))
    [ (-1, 1); (0, -1); (max_int, 0); (1, max_int) ]

let exceeding_the_limit_leaves_contents_unchanged () =
  let build = Build.create ~initial_capacity:0 ~limit:3 in
  Build.append build "abc";
  invalid_argument (fun () -> Build.append build "d");
  equal_string ~expected:"abc" (Build.contents build)

let capacity_must_fit_the_limit () =
  invalid_argument (fun () ->
      ignore (Build.create ~initial_capacity:4 ~limit:3))

let byte_appends_copy_the_input_before_it_changes () =
  let build = Build.create ~initial_capacity:0 ~limit:8 in
  let input = Bytes.of_string "01234" in
  Build.append_bytes_slice build input ~start:1 ~length:3;
  Bytes.fill input 0 5 'x';
  equal_string ~expected:"123" (Build.contents build);
  List.iter
    (fun (start, length) ->
      invalid_argument (fun () ->
          Build.append_bytes_slice build input ~start ~length))
    [ (-1, 1); (0, -1); (1, max_int) ];
  equal_string ~expected:"123" (Build.contents build)

let () =
  run "build"
    [
      case "chunked appends preserve published strings"
        chunked_appends_preserve_published_strings;
      case "clear retains capacity for reuse" clear_retains_capacity_for_reuse;
      case "invalid slices preserve contents"
        invalid_slices_leave_contents_unchanged;
      case "limit failures preserve contents"
        exceeding_the_limit_leaves_contents_unchanged;
      case "capacity fits the configured limit" capacity_must_fit_the_limit;
      case "byte appends copy before input mutation"
        byte_appends_copy_the_input_before_it_changes;
    ]
