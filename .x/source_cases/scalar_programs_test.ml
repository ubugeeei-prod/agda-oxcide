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

type case = { name : string; entry : int; expected : int }

let generate () =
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
  let entry name =
    match Hashtbl.find_opt (Lazy.force entries) ("enumeration." ^ name) with
    | Some id -> id
    | None -> Test.failf "missing %s" name
  in
  let naturals =
    List.mapi
      (fun index term ->
        let name = Printf.sprintf "n%d" index in
        { name; entry = entry name; expected = nat_value term })
      nat_terms
  in
  let booleans =
    List.mapi
      (fun index term ->
        let name = Printf.sprintf "b%d" index in
        { name; entry = entry name; expected = Bool.to_int (bool_value term) })
      bool_terms
  in
  (Lazy.force checked, naturals, booleans)
