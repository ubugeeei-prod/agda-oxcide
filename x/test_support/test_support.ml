type case = { name : string; exercise : unit -> unit }

exception Assertion_failed of string

let fail message = raise (Assertion_failed message)
let failf fmt = Printf.ksprintf fail fmt
let require condition message = if not condition then fail message

let equal_int ~expected actual =
  if expected <> actual then failf "expected %d, got %d" expected actual

let equal_string ~expected actual =
  if not (String.equal expected actual) then
    failf "expected %S, got %S" expected actual

let same expected actual =
  require (expected == actual) "expected the same object"

let measure_allocation name ~iterations ~expected action =
  Gc.full_major ();
  let before = Gc.allocated_bytes () in
  let checksum = action () in
  let allocated = Gc.allocated_bytes () -. before in
  Printf.printf "allocation: %s iterations=%d bytes=%.0f checksum=%d\n%!" name
    iterations allocated checksum;
  equal_int ~expected checksum;
  (* Counter boxing is constant overhead. At 100000 iterations, this threshold
     rejects even one allocated word per operation. *)
  if allocated > 512. then
    failf "%s allocated %.0f bytes across %d operations" name allocated
      iterations

let raises ~expected ~matches exercise =
  match exercise () with
  | () -> failf "expected %s, but the operation succeeded" expected
  | exception error ->
      if not (matches error) then
        failf "expected %s, got %s" expected (Printexc.to_string error)

let invalid_argument exercise =
  raises ~expected:"Invalid_argument"
    ~matches:(function Invalid_argument _ -> true | _ -> false)
    exercise

let case name exercise = { name; exercise }

let run suite cases =
  Printexc.record_backtrace true;
  List.iter
    (fun test ->
      match test.exercise () with
      | () -> ()
      | exception error ->
          let backtrace = Printexc.get_raw_backtrace () in
          let context =
            Printf.sprintf "%s / %s: %s" suite test.name
              (Printexc.to_string error)
          in
          Printexc.raise_with_backtrace (Failure context) backtrace)
    cases;
  Printf.printf "%s: %d named cases passed\n%!" suite (List.length cases)
