type t = { program : Cranelift.t; entry : Cranelift.func }
type error = Unsupported of string | Resource_limit | Backend_error of string

exception Refused of error

let unsupported message = raise_notrace (Refused (Unsupported message))

type boolean = { datatype : int; false_ : int; true_ : int }

let definition checked id =
  if id < Check.Hir.first_definition || id >= Check.Hir.global_count checked
  then unsupported "global outside the checked HIR";
  Check.Hir.definition checked id

let boolean checked datatype =
  let constructor id ordinal name =
    match definition checked id with
    | Core.Def result, Core.Constructor info ->
        result = datatype && info.datatype = datatype && info.ordinal = ordinal
        && info.parameters = 0 && info.fields = 0
        && String.equal (Check.Hir.global_name checked id) name
    | _ -> false
  in
  match definition checked datatype with
  | _, Core.Datatype info
    when info.defined && (not info.record) && info.parameters = 0
         && info.indices = 0
         && String.equal
              (Check.Hir.global_name checked datatype)
              "Agda.Builtin.Bool.Bool" -> (
      match info.constructors with
      | [| false_; true_ |]
        when constructor false_ 0 "Agda.Builtin.Bool.false"
             && constructor true_ 1 "Agda.Builtin.Bool.true" ->
          { datatype; false_; true_ }
      | _ -> unsupported "Boolean constructor representation")
  | _ -> unsupported "entry must return the checked builtin Boolean type"

let constant boolean block constructor =
  if constructor = boolean.false_ then Cranelift.iconst block 0
  else if constructor = boolean.true_ then Cranelift.iconst block 1
  else unsupported "constructor outside the checked Boolean type"

let earlier owner id =
  if id >= owner then unsupported "reference must precede its caller"

type lowering = {
  checked : Check.t;
  boolean : boolean;
  entry : Cranelift.func;
  mutable block : Cranelift.block;
  mutable remaining : int;
}

type inputs = #{
  arity : int;
  first : Cranelift.value or_null;
  second : Cranelift.value or_null;
}

let closed () = #{ arity = 0; first = Null; second = Null }

let argument inputs slot =
  match if slot = 0 then inputs.#first else inputs.#second with
  | This value -> value
  | Null -> unsupported "Boolean operand is missing"

let rec selector_type datatype arity = function
  | Core.Pi (binder, Core.Def domain, codomain)
    when arity > 0 && domain = datatype
         && binder.visibility = Core.Explicit
         && not binder.irrelevant ->
      selector_type datatype (arity - 1) codomain
  | Core.Def result -> arity = 0 && result = datatype
  | _ -> false

let spend state =
  if state.remaining = 0 then raise_notrace (Refused Resource_limit);
  state.remaining <- state.remaining - 1

(* Terms address bindings from the newest. Case-tree split slots are in
   introduction order, as are the two operands in [inputs]. *)
let rec emit state owner inputs term =
  spend state;
  match term with
  | Core.Var index when index >= 0 && index < inputs.#arity ->
      argument inputs (inputs.#arity - 1 - index)
  | Core.Con constructor -> constant state.boolean state.block constructor
  | Core.Def id when inputs.#arity = 0 -> (
      earlier owner id;
      match definition state.checked id with
      | ( Core.Def datatype,
          Core.Function
            { tree = Some (Core.Body term); constant = None; builtin = None } )
        when datatype = state.boolean.datatype ->
          emit state id (closed ()) term
      | _ -> unsupported "expected a closed Boolean definition")
  | Core.App (Core.Def id, operand) ->
      earlier owner id;
      let first = emit state owner inputs operand in
      selector state id #{ arity = 1; first = This first; second = Null }
  | Core.App (Core.App (Core.Def id, left), right) ->
      earlier owner id;
      spend state;
      let first = emit state owner inputs left in
      let second = emit state owner inputs right in
      selector state id #{ arity = 2; first = This first; second = This second }
  | _ -> unsupported "unsupported Boolean expression"

and selector state id inputs =
  match definition state.checked id with
  | ( signature,
      Core.Function { tree = Some tree; constant = None; builtin = None } )
    when selector_type state.boolean.datatype inputs.#arity signature ->
      emit_tree state id inputs 0 true tree
  | _ -> unsupported "expected a saturated explicit Boolean selector"

and emit_tree state owner inputs bound first_split = function
  | Core.Bind tree when bound < inputs.#arity ->
      emit_tree state owner inputs (bound + 1) first_split tree
  | Core.Body term when bound = inputs.#arity -> emit state owner inputs term
  | Core.Split
      {
        slot;
        data;
        branches = [: Some (0, no); Some (0, yes) :];
        index_refinements = None;
      }
    when slot >= 0 && slot < bound && data = state.boolean.datatype ->
      (* The application pays for its first split. Every additional split on
         either branch spends another visit. *)
      if not first_split then spend state;
      let input = argument inputs slot in
      let yes_block, _ = Cranelift.block state.entry ~parameters:0 in
      let no_block, _ = Cranelift.block state.entry ~parameters:0 in
      Cranelift.branch state.block input ~yes:yes_block ~no:no_block;
      state.block <- yes_block;
      let yes = emit_tree state owner inputs bound false yes in
      let yes_exit = state.block in
      state.block <- no_block;
      let no = emit_tree state owner inputs bound false no in
      let no_exit = state.block in
      (* Children can leave their own merges. Reserve the parent merge last so
         both exits jump forward. *)
      let join, result = Cranelift.block state.entry ~parameters:1 in
      Cranelift.jump yes_exit join [| yes |];
      Cranelift.jump no_exit join [| no |];
      state.block <- join;
      result.(0)
  | _ -> unsupported "Boolean selector requires an exhaustive Boolean case tree"

let lower checked ~entry:id =
  try
    match definition checked id with
    | ( Core.Def datatype,
        Core.Function
          { tree = Some (Core.Body term); constant = None; builtin = None } ) ->
        let boolean = boolean checked datatype in
        let program = Cranelift.create ~max_words:8_192 () in
        let entry = Cranelift.declare program ~parameters:0 in
        let block, _ = Cranelift.block entry ~parameters:0 in
        let state = { checked; boolean; entry; block; remaining = 256 } in
        let result = emit state id (closed ()) term in
        Cranelift.return state.block result;
        Ok { program; entry }
    | _ -> unsupported "entry must be a represented zero-argument definition"
  with
  | Refused error -> Error error
  | Cranelift.Error message -> Error (Backend_error message)

(* Report a Cranelift failure in the entry as a backend error. *)
let backend operation native =
  try operation native.program ~entry:native.entry
  with Cranelift.Error message -> Error (Backend_error message)

let run native =
  backend
    (fun program ~entry ->
      match Cranelift.run program ~entry with
      | 0L -> Ok false
      | 1L -> Ok true
      | _ ->
          Error
            (Backend_error "native Boolean result outside its representation"))
    native

let object_code native =
  backend
    (fun program ~entry -> Ok (Cranelift.object_code program ~entry))
    native

let dump native =
  backend (fun program ~entry -> Ok (Cranelift.dump program ~entry)) native
