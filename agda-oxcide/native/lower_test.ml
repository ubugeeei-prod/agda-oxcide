let describe, assert_eq, require, fail =
  Test.(describe, assert_eq, require, fail)

let () =
  describe "lower" @@ fun it ->
  let checked =
    lazy
      (match
         Check.run ~path:"programs.agda"
           (Source.of_string
              {|module programs where
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

boolean : Bool
boolean = false

natural : Nat
natural = 6 * 7

kind : Set₁
kind = Set
|})
       with
      | Ok checked -> checked
      | Error error -> fail error.message)
  in
  let lower name =
    let checked = Lazy.force checked in
    let qualified = "programs." ^ name in
    let rec find id =
      if id = Check.Hir.global_count checked then fail ("missing " ^ qualified)
      else if String.equal (Check.Hir.global_name checked id) qualified then id
      else find (id + 1)
    in
    Lower.lower checked ~entry:(find Check.Hir.first_definition)
  in
  it "should execute and dump the same admitted scalar programs" (fun () ->
      List.iter
        (fun (name, expected) ->
          let program = Result.get_ok (lower name) in
          assert_eq ~expected:(Ok expected) (Lower.run program);
          let dump = Result.get_ok (Lower.dump program) in
          require
            (String.starts_with ~prefix:"function u0:0() -> i64 " dump)
            "missing the zero-argument CLIF function";
          assert_eq ~expected:(Ok expected) (Lower.run program))
        [ ("boolean", Lower.Bool false); ("natural", Lower.Nat 42) ]);
  it "should publish an object only within its byte budget" (fun () ->
      List.iter
        (fun name ->
          let program = Result.get_ok (lower name) in
          let bytes =
            Result.get_ok (Lower.object_code ~max_bytes:65536 program)
          in
          let length = String.length bytes in
          require (length > 0) "expected a native object";
          assert_eq ~expected:(Ok bytes)
            (Lower.object_code ~max_bytes:length program);
          match Lower.object_code ~max_bytes:(length - 1) program with
          | Error (Lower.Limit _) -> ()
          | _ -> fail "expected a native object byte limit")
        [ "boolean"; "natural" ]);
  it "should refuse a checked result type outside the native subset" (fun () ->
      match lower "kind" with
      | Error (Lower.Unsupported _) -> ()
      | _ -> fail "expected an unsupported result type")

(* Enumerate the Bool and Nat programs of the native subset up to a fixed
   size, lower and execute each one, and compare the machine result with a
   reference computed here. Each program also carries the witness
   [main ≡ value] by [refl], so the checker's evaluator must agree with the
   same reference before anything is lowered. *)
type nat_term =
  | Literal of int
  | Zero
  | Suc of nat_term
  | Binary of char * nat_term * nat_term
  | Earlier of int * int

type bool_term =
  | Constant of bool
  | Unary of int * bool_term
  | Table of int * bool_term * bool_term
  | Selector of int * bool_term * bool_term

let () =
  describe "lower enumeration" @@ fun it ->
  let rec nat_value = function
    | Literal n -> n
    | Zero -> 0
    | Suc term -> nat_value term + 1
    | Binary ('+', a, b) -> nat_value a + nat_value b
    | Binary ('-', a, b) -> max 0 (nat_value a - nat_value b)
    | Binary (_, a, b) -> nat_value a * nat_value b
    | Earlier (_, value) -> value
  in
  let rec nat_text = function
    | Literal n -> string_of_int n
    | Zero -> "zero"
    | Suc term -> "suc (" ^ nat_text term ^ ")"
    | Binary (op, a, b) ->
        Printf.sprintf "(%s) %c (%s)" (nat_text a) op (nat_text b)
    | Earlier (index, _) -> Printf.sprintf "n%d" index
  in
  (* The unary function [u k] maps false to bit 0 of [k] and true to bit 1.
     The binary function [t k] reads its table from the four bits of [k]
     after a full split; [s k] splits only the first argument and returns
     the second argument, its negation, or a constant. *)
  let bit k index = (k lsr index) land 1 = 1 in
  let unary k value = bit k (if value then 1 else 0) in
  let table k a b = bit k ((if a then 2 else 0) + if b then 1 else 0) in
  let selector k a b =
    let pick shape =
      match shape with 0 -> b | 1 -> not b | 2 -> false | _ -> true
    in
    if a then pick (k lsr 2) else pick (k land 3)
  in
  let rec bool_value = function
    | Constant value -> value
    | Unary (k, a) -> unary k (bool_value a)
    | Table (k, a, b) -> table k (bool_value a) (bool_value b)
    | Selector (k, a, b) -> selector k (bool_value a) (bool_value b)
  in
  let rec bool_text = function
    | Constant value -> string_of_bool value
    | Unary (k, a) -> Printf.sprintf "u%d (%s)" k (bool_text a)
    | Table (k, a, b) ->
        Printf.sprintf "t%d (%s) (%s)" k (bool_text a) (bool_text b)
    | Selector (k, a, b) ->
        Printf.sprintf "s%d (%s) (%s)" k (bool_text a) (bool_text b)
  in
  let functions =
    let constant value = string_of_bool value in
    let unaries =
      List.init 4 (fun k ->
          Printf.sprintf "u%d : Bool → Bool\nu%d false = %s\nu%d true = %s\n" k
            k
            (constant (bit k 0))
            k
            (constant (bit k 1)))
    in
    let tables =
      List.init 16 (fun k ->
          Printf.sprintf "t%d : Bool → Bool → Bool\n" k
          ^ String.concat ""
              (List.map
                 (fun (a, b) ->
                   Printf.sprintf "t%d %b %b = %s\n" k a b
                     (constant (table k a b)))
                 [ (false, false); (false, true); (true, false); (true, true) ]))
    in
    let selectors =
      List.init 16 (fun k ->
          let result shape =
            match shape with
            | 0 -> "y"
            | 1 -> "u1 y"
            | 2 -> "false"
            | _ -> "true"
          in
          Printf.sprintf
            "s%d : Bool → Bool → Bool\ns%d false y = %s\ns%d true y = %s\n" k k
            (result (k land 3))
            k
            (result (k lsr 2)))
    in
    String.concat "\n" (unaries @ tables @ selectors)
  in
  let leaves = [ Zero; Literal 1; Literal 2; Literal 5 ] in
  let operators = [ '+'; '-'; '*' ] in
  let combine left right =
    List.concat_map
      (fun op ->
        List.concat_map
          (fun a -> List.map (fun b -> Binary (op, a, b)) right)
          left)
      operators
  in
  let small = leaves @ List.map (fun leaf -> Suc leaf) leaves in
  let shallow = small @ combine leaves leaves in
  (* Every program of depth one and every binary program of depth two. *)
  let nat_terms =
    shallow @ List.map (fun term -> Suc term) shallow @ combine shallow shallow
  in
  let constants = [ Constant false; Constant true ] in
  let arguments =
    constants
    @ List.concat_map
        (fun k -> List.map (fun c -> Unary (k, c)) constants)
        [ 0; 1; 2; 3 ]
  in
  let pairs f =
    List.concat_map
      (fun k ->
        List.concat_map
          (fun a -> List.map (fun b -> f k a b) arguments)
          arguments)
      (List.init 16 Fun.id)
  in
  let bool_terms =
    arguments
    @ List.concat_map
        (fun k -> List.map (fun a -> Unary (k, a)) arguments)
        [ 0; 1; 2; 3 ]
    @ pairs (fun k a b -> Table (k, a, b))
    @ pairs (fun k a b -> Selector (k, a, b))
  in
  (* Later naturals also reuse earlier definitions as closed aliases. *)
  let nat_terms =
    let indexed = List.mapi (fun index term -> (index, term)) nat_terms in
    nat_terms
    @ List.filter_map
        (fun (index, term) ->
          if index mod 17 = 0 then
            Some (Binary ('+', Earlier (index, nat_value term), Suc Zero))
          else None)
        indexed
  in
  let module_text =
    let buffer = Buffer.create (1 lsl 20) in
    Buffer.add_string buffer
      "module enumeration where\n\
       open import Agda.Builtin.Bool\n\
       open import Agda.Builtin.Nat\n\
       open import Agda.Builtin.Equality\n\n";
    Buffer.add_string buffer functions;
    List.iteri
      (fun index term ->
        Printf.bprintf buffer
          "\nn%d : Nat\nn%d = %s\nwn%d : n%d ≡ %d\nwn%d = refl\n" index index
          (nat_text term) index index (nat_value term) index)
      nat_terms;
    List.iteri
      (fun index term ->
        Printf.bprintf buffer
          "\nb%d : Bool\nb%d = %s\nwb%d : b%d ≡ %b\nwb%d = refl\n" index index
          (bool_text term) index index (bool_value term) index)
      bool_terms;
    Buffer.contents buffer
  in
  let checked =
    lazy
      (match
         Check.run ~max_steps:100_000_000 ~path:"enumeration.agda"
           (Source.of_string module_text)
       with
      | Ok checked -> checked
      | Error error ->
          Test.failf "%d:%d: %s" error.line error.column error.message)
  in
  let entries =
    lazy
      (let checked = Lazy.force checked in
       let table = Hashtbl.create 8192 in
       for
         id = Check.Hir.first_definition to Check.Hir.global_count checked - 1
       do
         Hashtbl.replace table (Check.Hir.global_name checked id) id
       done;
       table)
  in
  let execute name =
    let checked = Lazy.force checked in
    match Hashtbl.find_opt (Lazy.force entries) ("enumeration." ^ name) with
    | None -> Test.failf "missing %s" name
    | Some entry -> (
        match Lower.lower checked ~entry with
        | Error
            ( Lower.Unsupported reason
            | Lower.Limit reason
            | Lower.Backend_error reason ) ->
            Test.failf "%s was not lowered: %s" name reason
        | Ok program -> Lower.run program)
  in
  it "should agree with the evaluator on every enumerated natural program"
    (fun () ->
      require (List.length nat_terms > 9000) "the natural enumeration shrank";
      List.iteri
        (fun index term ->
          let name = Printf.sprintf "n%d" index in
          match execute name with
          | Ok (Lower.Nat value) when value = nat_value term -> ()
          | Ok _ | Error _ ->
              Test.failf "%s = %s ran to another value" name (nat_text term))
        nat_terms);
  it "should agree with the evaluator on every enumerated Boolean program"
    (fun () ->
      require (List.length bool_terms > 3000) "the Boolean enumeration shrank";
      List.iteri
        (fun index term ->
          let name = Printf.sprintf "b%d" index in
          match execute name with
          | Ok (Lower.Bool value) when value = bool_value term -> ()
          | Ok _ | Error _ ->
              Test.failf "%s = %s ran to another value" name (bool_text term))
        bool_terms)
