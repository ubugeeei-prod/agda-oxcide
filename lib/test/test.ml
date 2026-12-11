type test = { name : string; exercise : unit -> unit }
type registration = Collecting of test list | Closed

exception Assertion_failed of string

let describe suite define =
  let registration = ref (Collecting []) in
  let it name exercise =
    if not (String.starts_with ~prefix:"should " name) then
      Stdlib.invalid_arg "it: describe the expected behavior with 'should '";
    match !registration with
    | Collecting cases ->
        registration := Collecting ({ name; exercise } :: cases)
    | Closed -> Stdlib.invalid_arg "it: register cases before the suite runs"
  in
  let cases =
    Fun.protect
      (fun () ->
        define it;
        match !registration with
        | Collecting cases -> List.rev cases
        | Closed -> assert false)
      ~finally:(fun () -> registration := Closed)
  in
  Printexc.record_backtrace true;
  let progress = Sys.getenv_opt "AGX_TEST_PROGRESS" = Some "1" in
  List.iter
    (fun test ->
      if progress then Printf.printf "test: %s / %s\n%!" suite test.name;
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

let assert_eq ?show ~expected actual =
  if expected <> actual then
    match show with
    | Some show -> failf "expected %s, got %s" (show expected) (show actual)
    | None -> fail "expected structurally equal values"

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

let contains text fragment =
  let length = String.length fragment in
  let rec search position =
    position + length <= String.length text
    && (String.sub text position length = fragment || search (position + 1))
  in
  search 0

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
