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

let limits_are_checked_against_the_largest_string () =
  ignore (Build.create ~initial_capacity:0 ~limit:Sys.max_string_length);
  invalid_argument (fun () ->
      ignore
        (Build.create ~initial_capacity:0 ~limit:(Sys.max_string_length + 1)))

(* Storage doubles while doubling fits, then stops at the limit; a large
   limit is never reserved ahead of use. *)
let capacity_grows_by_doubling_within_the_limit () =
  let build = Build.create ~initial_capacity:4 ~limit:10 in
  Build.append build "12345";
  equal_int ~expected:8 (Build.capacity build);
  Build.append build "6789";
  equal_int ~expected:10 (Build.capacity build);
  Build.append build "0";
  equal_int ~expected:10 (Build.capacity build);
  invalid_argument (fun () -> Build.append build "x");
  let large = Build.create ~initial_capacity:4 ~limit:(1 lsl 20) in
  Build.append large "12345";
  equal_int ~expected:8 (Build.capacity large)

(* Ranges that touch either end are accepted; the rest are rejected by the
   range check itself, before any byte is read. *)
let slice_ranges_are_checked_before_reading () =
  let rejected message append =
    raises ~expected:message
      ~matches:(function
        | Invalid_argument found -> String.equal found message | _ -> false)
      append
  in
  List.iter
    (fun (start, length, expected) ->
      let build = Build.create ~initial_capacity:0 ~limit:8 in
      Build.append_slice build "abc" ~start ~length;
      Build.append_bytes_slice build (Bytes.of_string "abc") ~start ~length;
      equal_string ~expected:(expected ^ expected) (Build.contents build))
    [ (0, 0, ""); (0, 3, "abc"); (3, 0, ""); (1, 2, "bc") ];
  List.iter
    (fun (start, length) ->
      let build = Build.create ~initial_capacity:0 ~limit:8 in
      rejected "Build.append_slice: invalid byte range" (fun () ->
          Build.append_slice build "abc" ~start ~length);
      rejected "Build.append_bytes_slice: invalid byte range" (fun () ->
          Build.append_bytes_slice build (Bytes.of_string "abc") ~start ~length))
    [ (-1, 1); (0, -1); (1, 3); (3, 1); (4, 0) ]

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
  describe "build"
    [
      it "should ensure that chunked appends preserve published strings"
        chunked_appends_preserve_published_strings;
      it "should ensure that clear retains capacity for reuse"
        clear_retains_capacity_for_reuse;
      it "should ensure that invalid slices preserve contents"
        invalid_slices_leave_contents_unchanged;
      it "should ensure that limit failures preserve contents"
        exceeding_the_limit_leaves_contents_unchanged;
      it "should ensure that capacity fits the configured limit"
        capacity_must_fit_the_limit;
      it "should ensure that limits are checked against the largest string"
        limits_are_checked_against_the_largest_string;
      it "should ensure that capacity grows by doubling within the limit"
        capacity_grows_by_doubling_within_the_limit;
      it "should ensure that slice ranges are checked before reading"
        slice_ranges_are_checked_before_reading;
      it "should ensure that byte appends copy before input mutation"
        byte_appends_copy_the_input_before_it_changes;
    ]
