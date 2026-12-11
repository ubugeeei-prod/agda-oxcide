type t = { program : Cranelift.t; entry : Cranelift.func; expected : int }

type error =
  | Unsupported of string
  | Out_of_range
  | Resource_limit
  | Backend_error of string

exception Refused of error

let unsupported message = raise_notrace (Refused (Unsupported message))

type natural = { datatype : int; zero : int; suc : int }
type value = #{ code : Cranelift.value; magnitude : int }

type lowering = {
  checked : Check.t;
  natural : natural;
  block : Cranelift.block;
  mutable remaining : int;
}

let definition checked id =
  if id < Check.Hir.first_definition || id >= Check.Hir.global_count checked
  then unsupported "global outside the checked HIR";
  Check.Hir.definition checked id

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

let earlier owner id =
  if id >= owner then unsupported "reference must precede its caller"

let spend state =
  if state.remaining = 0 then raise_notrace (Refused Resource_limit);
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
      earlier owner id;
      match definition state.checked id with
      | ( Core.Def datatype,
          Core.Function
            { tree = Some (Core.Body term); constant = None; builtin = None } )
        when datatype = state.natural.datatype ->
          emit state id term
      | _ -> unsupported_value "expected a closed natural definition")
  | Core.App (Core.App (Core.Def id, left), right) ->
      earlier owner id;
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
        let program = Cranelift.create ~max_words:8_192 () in
        let entry = Cranelift.declare program ~parameters:0 in
        let block, _ = Cranelift.block entry ~parameters:0 in
        let state = { checked; natural; block; remaining = 256 } in
        let result = emit state id term in
        Cranelift.return block result.#code;
        Ok { program; entry; expected = result.#magnitude }
    | _ -> unsupported "entry must be a represented zero-argument definition"
  with
  | Refused error -> Error error
  | Core.Resource_exhausted Core.Literal -> Error Out_of_range
  | Cranelift.Error message -> Error (Backend_error message)

(* Report a Cranelift failure in the entry as a backend error. *)
let backend operation native =
  try operation native.program ~entry:native.entry
  with Cranelift.Error message -> Error (Backend_error message)

let run native =
  backend
    (fun program ~entry ->
      if Cranelift.run program ~entry = Int64.of_int native.expected then
        Ok native.expected
      else Error (Backend_error "native natural result disagrees with lowering"))
    native

let object_code native =
  backend
    (fun program ~entry -> Ok (Cranelift.object_code program ~entry))
    native

let dump native =
  backend (fun program ~entry -> Ok (Cranelift.dump program ~entry)) native
