type t = { typing : Typing.t; declarations : int }
type diagnostic = { token : int; message : string }

exception Error of diagnostic
exception Resource_exhausted

type context = {
  tokens : Lexer.t;
  names : Interner.t;
  mutable globals : int array;
}

let declarations result = result.declarations
let typing result = result.typing
let fail token message = raise (Error { token; message })

let symbol context index =
  let token = Lexer.token context.tokens index in
  Interner.intern context.names
    (Lexer.source context.tokens)
    ~start:token.#start ~length:token.#length

let slot context symbol =
  let index = Interner.index context.names symbol in
  if index >= Array.length context.globals then (
    let capacity =
      max (index + 1) (max 16 (2 * Array.length context.globals))
    in
    let globals = Array.make capacity (-1) in
    Array.blit context.globals 0 globals 0 (Array.length context.globals);
    context.globals <- globals);
  index

let rec local index locals symbol =
  match locals with
  | [] -> None
  | Some current :: _ when Interner.same current symbol -> Some index
  | _ :: rest -> local (index + 1) rest symbol

let introduce context locals (binder : Surface.binder) =
  Option.map (symbol context) binder.name :: locals

let visibility = function
  | Surface.Explicit -> Typing.Explicit
  | Surface.Implicit -> Typing.Implicit

let rec lower context locals depth (expression : Surface.expression) =
  if depth > 128 then raise Resource_exhausted;
  match expression.form with
  | Surface.Universe level -> Typing.Sort level
  | Surface.Name index -> (
      let symbol = symbol context index in
      match local 0 locals symbol with
      | Some index -> Typing.Var index
      | None ->
          let global = context.globals.(slot context symbol) in
          if global < 0 then
            fail index
              ("unbound or unsupported name: "
              ^ Interner.text context.names symbol);
          Typing.Global global)
  | Surface.Goal -> fail expression.first "unsolved goal"
  | Surface.Group inner -> lower context locals (depth + 1) inner
  | Surface.Function (binder, domain, codomain) ->
      let domain = lower context locals (depth + 1) domain in
      let codomain =
        lower context (introduce context locals binder) (depth + 1) codomain
      in
      Typing.Pi (visibility binder.visibility, domain, codomain)
  | Surface.Lambda (binder, body) ->
      Typing.Lam
        ( visibility binder.visibility,
          lower context (introduce context locals binder) (depth + 1) body )
  | Surface.Application (mode, fn, argument) ->
      let fn = lower context locals (depth + 1) fn in
      let argument = lower context locals (depth + 1) argument in
      Typing.App (visibility mode, fn, argument)

type solver =
  Typing.expected ->
  string option list ->
  Surface.expression ->
  Typing.term option

let rec body context solve expected locals depth parameters
    (expression : Surface.expression) =
  if depth > 128 then raise Resource_exhausted;
  match (parameters, expression.form) with
  | [], Surface.Lambda (binder, inner) ->
      body context solve expected locals depth [ binder ] inner
  | [], Surface.Goal -> (
      match solve with
      | None -> fail expression.first "unsolved goal"
      | Some solve -> (
          let names =
            List.map (Option.map (Interner.text context.names)) locals
          in
          match solve expected names expression with
          | Some term -> term
          | None -> fail expression.first "unsolved goal"))
  | [], _ -> lower context locals depth expression
  | parameter :: rest, _ -> (
      match Typing.visibility expected with
      | Some Typing.Implicit when parameter.visibility = Surface.Explicit ->
          Typing.Lam
            ( Typing.Implicit,
              body context solve (Typing.enter expected) (None :: locals)
                (depth + 1) parameters expression )
      | Some required when required = visibility parameter.visibility ->
          Typing.Lam
            ( required,
              body context solve (Typing.enter expected)
                (introduce context locals parameter)
                (depth + 1) rest expression )
      | Some _ ->
          fail expression.first
            "function parameter visibility does not match its type"
      | None -> fail expression.first "too many function parameters")

let reserve context token =
  let name = symbol context token in
  let index = slot context name in
  if context.globals.(index) <> -1 then fail token "duplicate declaration";
  context.globals.(index) <- -2;
  index

let definition context typing solve (declaration : Surface.definition) =
  let index = reserve context declaration.name in
  let annotation = lower context [] 0 declaration.signature in
  let expected =
    try Typing.prepare typing annotation
    with Typing.Error error ->
      fail declaration.signature.first (Typing.error_message error)
  in
  let term =
    body context solve expected [] 0 declaration.parameters declaration.body
  in
  let global =
    try Typing.define_prepared expected ~body:term
    with Typing.Error error ->
      fail declaration.body.first (Typing.error_message error)
  in
  context.globals.(index) <- global

let datatype context typing (declaration : Surface.datatype) =
  let index = reserve context declaration.name in
  let annotation = lower context [] 0 declaration.signature in
  let level =
    try Typing.sort_level typing annotation
    with Typing.Error error ->
      fail declaration.signature.first (Typing.error_message error)
  in
  let count = ref 0 in
  let constructors =
    List.map
      (fun (constructor : Surface.constructor) ->
        if !count = 1024 then raise Resource_exhausted;
        incr count;
        (constructor, reserve context constructor.name))
      declaration.constructors
  in
  try
    ignore
      (Typing.define_data typing ~level ~constructors:(fun global ->
           context.globals.(index) <- global;
           List.iteri
             (fun ordinal (_, index) ->
               context.globals.(index) <- global + ordinal + 1)
             constructors;
           List.map
             (fun ((constructor : Surface.constructor), _) ->
               lower context [] 0 constructor.signature)
             constructors))
  with
  | Typing.Error error ->
      fail declaration.signature.first (Typing.error_message error)
  | Typing.Constructor_error (ordinal, error) ->
      let constructor, _ = List.nth constructors ordinal in
      fail constructor.signature.first (Typing.error_message error)

let check ?(max_steps = 1_000_000) ?solve file =
  let typing = Typing.create ~max_steps () in
  let context =
    {
      tokens = Surface.tokens file;
      names = Interner.create ~capacity:100_000;
      globals = [||];
    }
  in
  List.iter
    (function
      | Surface.Definition declaration ->
          definition context typing solve declaration
      | Surface.Datatype declaration -> datatype context typing declaration)
    (Surface.declarations file);
  { typing; declarations = Typing.globals typing }
