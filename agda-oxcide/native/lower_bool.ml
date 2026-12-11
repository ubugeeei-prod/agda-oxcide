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

let rec emit state owner receiver term =
  if state.remaining = 0 then raise_notrace (Refused Resource_limit);
  state.remaining <- state.remaining - 1;
  match (term, receiver) with
  | Core.Var 0, Some input -> input
  | Core.Con constructor, _ -> constant state.boolean state.block constructor
  | Core.Def id, None -> (
      earlier owner id;
      match definition state.checked id with
      | ( Core.Def datatype,
          Core.Function
            { tree = Some (Core.Body term); constant = None; builtin = None } )
        when datatype = state.boolean.datatype ->
          emit state id None term
      | _ -> unsupported "expected a closed Boolean definition")
  | Core.App (Core.Def id, argument), _ ->
      earlier owner id;
      let input = emit state owner receiver argument in
      selector state id input
  | _ -> unsupported "unsupported Boolean expression"

and selector state id input =
  let boolean = state.boolean in
  let receiver = Some input in
  match definition state.checked id with
  | ( Core.Pi (binder, Core.Def domain, Core.Def codomain),
      Core.Function
        { tree = Some (Core.Bind tree); constant = None; builtin = None } )
    when domain = boolean.datatype
         && codomain = boolean.datatype
         && binder.visibility = Core.Explicit
         && not binder.irrelevant -> (
      match tree with
      | Core.Body term -> emit state id receiver term
      | Core.Split
          {
            slot = 0;
            data;
            branches = [| Some (0, Core.Body no); Some (0, Core.Body yes) |];
            index_refinements = None;
          }
        when data = boolean.datatype ->
          let yes_block, _ = Cranelift.block state.entry ~parameters:0 in
          let no_block, _ = Cranelift.block state.entry ~parameters:0 in
          Cranelift.branch state.block input ~yes:yes_block ~no:no_block;
          state.block <- yes_block;
          let yes = emit state id receiver yes in
          let yes_exit = state.block in
          state.block <- no_block;
          let no = emit state id receiver no in
          let no_exit = state.block in
          (* A nested selector may end in its own merge. Allocate the outer
             merge after both branches to keep their exit edges forward. *)
          let join, result = Cranelift.block state.entry ~parameters:1 in
          Cranelift.jump yes_exit join [| yes |];
          Cranelift.jump no_exit join [| no |];
          state.block <- join;
          result.(0)
      | _ -> unsupported "Boolean selector requires an exhaustive single split")
  | _ -> unsupported "expected an explicit unary Boolean selector"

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
        let result = emit state id None term in
        Cranelift.return state.block result;
        Ok { program; entry }
    | _ -> unsupported "entry must be a represented zero-argument definition"
  with
  | Refused error -> Error error
  | Cranelift.Error message -> Error (Backend_error message)

let run native =
  try
    match Cranelift.run native.program ~entry:native.entry with
    | 0L -> Ok false
    | 1L -> Ok true
    | _ ->
        Error (Backend_error "native Boolean result outside its representation")
  with Cranelift.Error message -> Error (Backend_error message)

let object_code native =
  try Ok (Cranelift.object_code native.program ~entry:native.entry)
  with Cranelift.Error message -> Error (Backend_error message)

let dump native =
  try Ok (Cranelift.dump native.program ~entry:native.entry)
  with Cranelift.Error message -> Error (Backend_error message)
