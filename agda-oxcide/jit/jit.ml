type value = Bool of bool | Nat of int

module Constants = Scalar.Make (struct
  type t = unit
  type value = int

  let literal () n = n
  let binary () _ ~magnitude _ _ = magnitude

  let branch () input ~yes ~no =
    (* Check both arms in source lowering order before returning the result. *)
    let yes = yes () in
    let no = no () in
    if input = 0 then no else yes
end)

let admitted f =
  try Ok (f ()) with
  | Scalar.Refused (Scalar.Unsupported reason) ->
      Error (Scalar.Unsupported_entry reason)
  | Scalar.Refused Scalar.Resource_limit -> Error Scalar.visit_limit
  | Core.Resource_exhausted Core.Literal -> Error Scalar.out_of_range

let decode kind result =
  match kind with
  | Scalar.Bool_result -> Bool (result = 1)
  | Nat_result -> Nat result

let run checked ~entry =
  match Scalar.kind checked ~entry with
  | Error _ as failure -> failure
  | Ok kind ->
      admitted (fun () ->
          let reduce =
            match kind with
            | Scalar.Bool_result -> Constants.boolean
            | Nat_result -> Constants.natural
          in
          decode kind (reduce () checked ~entry))

(* Bit zero describes false and bit one true. Composition of unary Boolean
   functions can therefore fold every nested case in the admitted tree. *)
module Boolean = Scalar.Make (struct
  type t = unit
  type value = int

  let literal () n = if n = 0 then 0 else 3
  let binary () _ ~magnitude _ _ = magnitude

  let branch () input ~yes ~no =
    let yes = yes () in
    let no = no () in
    input land yes lor (3 lxor input land no)
end)

type residual =
  | Constant of value
  | Select of { if_false : value; if_true : value }

let interpret plan input =
  match plan with
  | Constant value -> value
  | Select { if_false; if_true } -> if input then if_true else if_false

type vector = Nonempty.t

let nonempty_vector = Nonempty.of_naturals

let specialize ?vector checked ~entry ~argument =
  admitted (fun () ->
      let if_false, if_true =
        match vector with
        | Some xs ->
            let no, yes = Nonempty.project checked ~entry xs in
            (Nat no, Nat yes)
        | None -> (
            match Scalar.definition checked entry with
            | Core.Pi (_, Core.Def domain, Core.Def result), _
              when domain = result ->
                let bits = Boolean.boolean_function () checked ~entry 2 in
                (Bool (bits land 1 <> 0), Bool (bits land 2 <> 0))
            | _ ->
                let no, yes = Constants.indexed_function () checked ~entry in
                (decode (fst no) (snd no), decode (fst yes) (snd yes)))
      in
      match argument with
      | Some input -> Constant (if input then if_true else if_false)
      | None when if_false = if_true -> Constant if_false
      | None -> Select { if_false; if_true })

type implementation =
  | Immediate of value
  | Interpreted of residual
  | Native of { code : Word_select.t; no : value; yes : value }

(* Each cache belongs to a single checked snapshot. Published entries are
   self-contained: instructions embed only immediates, never HIR pointers. *)
type compiled = {
  owner : Check.t;
  entry : int;
  implementation : implementation;
  vector_head : int;
}

type session = { checked : Check.t; slots : compiled option array }

let session checked = { checked; slots = Array.make 16 None }

let prepare ?vector session ~entry =
  let vector_head =
    match vector with None -> -1 | Some xs -> Nonempty.head xs
  in
  let slot = entry land 15 in
  match session.slots.(slot) with
  | Some program when program.entry = entry && program.vector_head = vector_head
    ->
      Ok program
  | _ ->
      Result.bind (specialize ?vector session.checked ~entry ~argument:None)
        (fun plan ->
          let word = function Bool b -> Bool.to_int b | Nat n -> n in
          let implementation =
            match plan with
            | Constant value -> Immediate value
            | Select { if_false; if_true } -> (
                match
                  Word_select.compile ~if_false:(word if_false)
                    ~if_true:(word if_true)
                with
                | Some code -> Native { code; no = if_false; yes = if_true }
                | None -> Interpreted plan)
          in
          let program =
            { owner = session.checked; entry; vector_head; implementation }
          in
          session.slots.(slot) <- Some program;
          Ok program)

let call program input =
  match program.implementation with
  | Immediate value -> value
  | Interpreted plan -> interpret plan input
  | Native { code; no; yes } -> (
      let word = Word_select.call code input in
      match if input then yes else no with
      | Bool _ -> Bool (word = 1)
      | Nat _ -> Nat word)

let origin program = (program.owner, program.entry)
