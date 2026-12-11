type t = Lower_entry.t
type error = Unsupported of string | Resource_limit | Backend_error of string

let definition, earlier, unsupported =
  Lower_entry.(definition, earlier, unsupported)

type boolean = { datatype : int; false_ : int; true_ : int }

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
  if state.remaining = 0 then
    raise_notrace (Lower_entry.Refused Lower_entry.Resource_limit);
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
      earlier ~owner id;
      match definition state.checked id with
      | ( Core.Def datatype,
          Core.Function
            { tree = Some (Core.Body term); constant = None; builtin = None } )
        when datatype = state.boolean.datatype ->
          emit state id (closed ()) term
      | _ -> unsupported "expected a closed Boolean definition")
  | Core.App (Core.Def id, operand) ->
      earlier ~owner id;
      let first = emit state owner inputs operand in
      selector state id #{ arity = 1; first = This first; second = Null }
  | Core.App (Core.App (Core.Def id, left), right) ->
      earlier ~owner id;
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
        let native, block = Lower_entry.create () in
        let entry = native.entry in
        let state = { checked; boolean; entry; block; remaining = 256 } in
        let result = emit state id (closed ()) term in
        Cranelift.return state.block result;
        Ok native
    | _ -> unsupported "entry must be a represented zero-argument definition"
  with
  | Lower_entry.Refused (Lower_entry.Unsupported reason) ->
      Error (Unsupported reason)
  | Lower_entry.Refused Lower_entry.Resource_limit -> Error Resource_limit
  | Cranelift.Error message -> Error (Backend_error message)

let backend_error message = Backend_error message

let run native =
  match Lower_entry.run native with
  | Ok 0L -> Ok false
  | Ok 1L -> Ok true
  | Ok _ ->
      Error (Backend_error "native Boolean result outside its representation")
  | Error message -> Error (Backend_error message)

let object_code native =
  Lower_entry.object_code native |> Result.map_error backend_error

let dump native = Lower_entry.dump native |> Result.map_error backend_error
