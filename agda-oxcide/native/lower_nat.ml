type t = { native : Lower_entry.t; expected : int }

type error =
  | Unsupported of string
  | Out_of_range
  | Resource_limit
  | Backend_error of string

let definition, earlier, unsupported =
  Lower_entry.(definition, earlier, unsupported)

type natural = { datatype : int; zero : int; suc : int }
type value = #{ code : Cranelift.value; magnitude : int }

type lowering = {
  checked : Check.t;
  natural : natural;
  block : Cranelift.block;
  mutable remaining : int;
}

let explicit (binder : Core.binder) =
  binder.visibility = Core.Explicit && not binder.irrelevant

let natural checked datatype =
  let constructor id ordinal fields name =
    match definition checked id with
    | type_, Core.Constructor info -> (
        info.datatype = datatype && info.ordinal = ordinal
        && info.parameters = 0 && info.fields = fields
        && String.equal (Check.Hir.global_name checked id) name
        &&
        match type_ with
        | Core.Def result -> fields = 0 && result = datatype
        | Core.Pi (binder, Core.Def domain, Core.Def result) ->
            fields = 1 && domain = datatype && result = datatype
            && explicit binder
        | _ -> false)
    | _ -> false
  in
  match definition checked datatype with
  | _, Core.Datatype info
    when info.defined && (not info.record) && info.parameters = 0
         && info.indices = 0
         && String.equal
              (Check.Hir.global_name checked datatype)
              "Agda.Builtin.Nat.Nat" -> (
      match info.constructors with
      | [| zero; suc |]
        when constructor zero 0 0 "Agda.Builtin.Nat.zero"
             && constructor suc 1 1 "Agda.Builtin.Nat.suc" ->
          { datatype; zero; suc }
      | _ -> unsupported "natural constructor representation")
  | _ -> unsupported "entry must return the checked builtin natural type"

type arithmetic = Plus | Minus | Times

let arithmetic state id =
  let datatype = state.natural.datatype in
  match definition state.checked id with
  | ( Core.Pi
        ( left,
          Core.Def domain,
          Core.Pi (right, Core.Def argument, Core.Def result) ),
      Core.Function { tree = Some _; constant = None; builtin = Some builtin } )
    when domain = datatype && argument = datatype && result = datatype
         && explicit left && explicit right -> (
      match builtin with
      | Core.Nat_plus -> Plus
      | Core.Nat_minus -> Minus
      | Core.Nat_times -> Times
      | _ -> unsupported "unsupported natural builtin")
  | _ -> unsupported "expected a checked natural arithmetic builtin"

let spend state =
  if state.remaining = 0 then
    raise_notrace (Lower_entry.Refused Lower_entry.Resource_limit);
  state.remaining <- state.remaining - 1

let literal block magnitude =
  #{ code = Cranelift.iconst block magnitude; magnitude }

let unsupported_value reason =
  (* The pinned raise primitive returns a value layout. Raise before forming
     the unboxed product. *)
  let code = unsupported reason in
  #{ code; magnitude = 0 }

let emit_binary block operation left right =
  match operation with
  | Plus ->
      let magnitude = Core.checked_add left.#magnitude right.#magnitude in
      #{
         code = Cranelift.binary block Cranelift.Add left.#code right.#code;
         magnitude;
       }
  | Times ->
      let magnitude = Core.checked_mul left.#magnitude right.#magnitude in
      #{
         code = Cranelift.binary block Cranelift.Mul left.#code right.#code;
         magnitude;
       }
  | Minus ->
      if left.#magnitude < right.#magnitude then literal block 0
      else
        #{
           code = Cranelift.binary block Cranelift.Sub left.#code right.#code;
           magnitude = left.#magnitude - right.#magnitude;
         }

let rec emit state owner term =
  spend state;
  match term with
  | Core.Lit (Core.Nat number) when number >= 0 -> literal state.block number
  | Core.Con id when id = state.natural.zero -> literal state.block 0
  | Core.App (Core.Con id, operand) when id = state.natural.suc ->
      let value = emit state owner operand in
      emit_binary state.block Plus value (literal state.block 1)
  | Core.Def id -> (
      earlier ~owner id;
      match definition state.checked id with
      | ( Core.Def datatype,
          Core.Function
            { tree = Some (Core.Body term); constant = None; builtin = None } )
        when datatype = state.natural.datatype ->
          emit state id term
      | _ -> unsupported_value "expected a closed natural definition")
  | Core.App (Core.App (Core.Def id, left), right) ->
      earlier ~owner id;
      spend state;
      let operation = arithmetic state id in
      let left = emit state owner left in
      let right = emit state owner right in
      emit_binary state.block operation left right
  | _ -> unsupported_value "unsupported natural expression"

let lower checked ~entry:id =
  try
    match definition checked id with
    | ( Core.Def datatype,
        Core.Function
          { tree = Some (Core.Body term); constant = None; builtin = None } ) ->
        let natural = natural checked datatype in
        let native, block = Lower_entry.create () in
        let state = { checked; natural; block; remaining = 256 } in
        let result = emit state id term in
        Cranelift.return block result.#code;
        Ok { native; expected = result.#magnitude }
    | _ -> unsupported "entry must be a represented zero-argument definition"
  with
  | Lower_entry.Refused (Lower_entry.Unsupported reason) ->
      Error (Unsupported reason)
  | Lower_entry.Refused Lower_entry.Resource_limit -> Error Resource_limit
  | Core.Resource_exhausted Core.Literal -> Error Out_of_range
  | Cranelift.Error message -> Error (Backend_error message)

let backend_error message = Backend_error message

let run lowered =
  match Lower_entry.run lowered.native with
  | Ok value when value = Int64.of_int lowered.expected -> Ok lowered.expected
  | Ok _ ->
      Error (Backend_error "native natural result disagrees with lowering")
  | Error message -> Error (Backend_error message)

let object_code lowered =
  Lower_entry.object_code lowered.native |> Result.map_error backend_error

let dump lowered =
  Lower_entry.dump lowered.native |> Result.map_error backend_error
