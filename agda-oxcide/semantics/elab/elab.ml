type t = { typing : Typing.t; declarations : int }
type diagnostic = { token : int; message : string }

exception Error of diagnostic
exception Resource_exhausted

type recursion = {
  self : Intern.symbol;
  visibility : Lossless.visibility;
  hypotheses : (int * int) list;
}

type context = {
  typing : Typing.t;
  tokens : Lex.t;
  names : Intern.t;
  mutable globals : int array;
  mutable recursion : recursion option;
}

let declarations result = result.declarations
let typing (result : t) = result.typing
let fail token message = raise (Error { token; message })

let sort_prefix tokens index =
  let token = Lex.token tokens index in
  token.#length >= 3
  && Source.equal_slice (Lex.source tokens) ~start:token.#start
       (Source.of_string "Set") ~other_start:0 ~length:3

let sort_spelling tokens index =
  if not (sort_prefix tokens index) then None
  else
    let token = Lex.token tokens index in
    let bytes = Source.bytes (Lex.source tokens) in
    let position = ref (token.#start + 3) in
    let level = ref 0 in
    let valid = ref true in
    while !position < token.#start + token.#length do
      let decoded = Utf8.decode bytes ~offset:!position in
      if decoded.#scalar < 0x2080 || decoded.#scalar > 0x2089 then
        valid := false
      else if !level <= 1024 then
        level := min 1025 ((!level * 10) + decoded.#scalar - 0x2080);
      position := !position + decoded.#width
    done;
    if !valid && !level >= 1024 then
      fail index "universe level is outside the supported range";
    if !valid then Some !level else None

let symbol context index =
  let token = Lex.token context.tokens index in
  Intern.intern context.names
    (Lex.source context.tokens)
    ~start:token.#start ~length:token.#length

let slot context symbol =
  let index = Intern.index context.names symbol in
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
  | Some current :: _ when Intern.same current symbol -> Some index
  | _ :: rest -> local (index + 1) rest symbol

let introduce context locals (binder : Lossless.binder) =
  Option.map (symbol context) binder.name :: locals

let visibility = function
  | Lossless.Explicit -> Typing.Explicit
  | Lossless.Implicit -> Typing.Implicit

let named context locals index =
  let source = Lex.source context.tokens in
  let token = Lex.token context.tokens index in
  let unbound () =
    match sort_spelling context.tokens index with
    | Some level -> Typing.Sort level
    | None ->
        fail index
          ("unbound or unsupported name: " ^ Lex.text context.tokens index)
  in
  let resolve symbol =
    match local 0 locals symbol with
    | Some index -> Typing.Var index
    | None ->
        let global = context.globals.(slot context symbol) in
        if global < 0 then unbound () else Typing.Global global
  in
  if sort_prefix context.tokens index then
    match
      Intern.lookup context.names source ~start:token.#start
        ~length:token.#length
    with
    | None -> unbound ()
    | Some symbol -> resolve symbol
  else resolve (symbol context index)

let known_constructor context token =
  if (Lex.token context.tokens token).#kind = Lex.Underscore then None
  else
    let global = context.globals.(slot context (symbol context token)) in
    if global < 0 then None
    else
      try
        let _ = Typing.constructor context.typing global in
        Some global
      with Typing.Error Typing.Expected_constructor -> None

let bind_pattern context locals pattern =
  let token = Lossless.pattern_name pattern in
  (match pattern with
  | Lossless.Apply_pattern { arguments = _ :: _; _ } ->
      fail token "nested constructor patterns are not supported yet"
  | _ -> ());
  if Option.is_some (known_constructor context token) then
    fail token "this constructor pattern requires another case split";
  if (Lex.token context.tokens token).#kind = Lex.Underscore then None :: locals
  else
    let name = symbol context token in
    if Option.is_some (local 0 locals name) then
      fail token "duplicate pattern variable";
    Some name :: locals

let rec ungroup depth (expression : Lossless.expression) =
  if depth > 128 then raise Resource_exhausted;
  match expression.form with
  | Lossless.Group inner -> ungroup (depth + 1) inner
  | _ -> expression

let rec application_spine depth arguments (expression : Lossless.expression) =
  if depth > 128 then raise Resource_exhausted;
  match expression.form with
  | Lossless.Group inner -> application_spine (depth + 1) arguments inner
  | Lossless.Application (visibility, fn, argument) ->
      application_spine (depth + 1) ((visibility, argument) :: arguments) fn
  | _ -> (expression, arguments)

let rec lower context locals depth (expression : Lossless.expression) =
  if depth > 128 then raise Resource_exhausted;
  match expression.form with
  | Lossless.Name index -> named context locals index
  | Lossless.Goal -> fail expression.first "unsolved goal"
  | Lossless.Group inner -> lower context locals (depth + 1) inner
  | Lossless.Function (binder, domain, codomain) ->
      let domain = lower context locals (depth + 1) domain in
      let codomain =
        lower context (introduce context locals binder) (depth + 1) codomain
      in
      Typing.Pi (visibility binder.visibility, domain, codomain)
  | Lossless.Lambda (binder, body) ->
      Typing.Lam
        ( visibility binder.visibility,
          lower context (introduce context locals binder) (depth + 1) body )
  | Lossless.Application (mode, fn, argument) -> (
      match context.recursion with
      | Some recursion ->
          lower_application context recursion locals depth expression
      | None ->
          let fn = lower context locals (depth + 1) fn in
          let argument = lower context locals (depth + 1) argument in
          Typing.App (visibility mode, fn, argument))

and lower_application context recursion locals depth expression =
  let head, arguments = application_spine depth [] expression in
  let apply fn arguments =
    List.fold_left
      (fun fn (mode, argument) ->
        Typing.App
          (visibility mode, fn, lower context locals (depth + 1) argument))
      fn arguments
  in
  match head.form with
  | Lossless.Name token
    when Intern.same (symbol context token) recursion.self
         && local 0 locals recursion.self = None ->
      let first, rest =
        match arguments with
        | (mode, first) :: rest when mode = recursion.visibility -> (first, rest)
        | _ -> fail token "recursive calls must preserve argument visibility"
      in
      let first = ungroup depth first in
      let count = List.length locals in
      let child =
        match first.form with
        | Lossless.Name name -> (
            match local 0 locals (symbol context name) with
            | Some index -> count - index - 1
            | None -> -1)
        | _ -> -1
      in
      let hypothesis =
        match List.assoc_opt child recursion.hypotheses with
        | Some level -> Typing.Var (count - level - 1)
        | None ->
            fail first.first
              "recursive call is not on a direct smaller constructor field"
      in
      apply hypothesis rest
  | _ -> apply (lower context locals (depth + 1) head) arguments

type solver =
  Typing.expected ->
  string option list ->
  Lossless.expression ->
  Typing.term option

let rec body context solve expected locals depth parameters
    (expression : Lossless.expression) =
  if depth > 128 then raise Resource_exhausted;
  match (parameters, expression.form) with
  | [], Lossless.Group inner ->
      body context solve expected locals (depth + 1) [] inner
  | [], Lossless.Lambda (binder, inner) -> (
      match Typing.visibility expected with
      | Some Typing.Implicit when binder.visibility = Lossless.Explicit ->
          Typing.Lam
            ( Typing.Implicit,
              body context solve (Typing.enter expected) (None :: locals)
                (depth + 1) [] expression )
      | Some required when required = visibility binder.visibility ->
          Typing.Lam
            ( required,
              body context solve (Typing.enter expected)
                (introduce context locals binder)
                (depth + 1) [] inner )
      | _ ->
          fail expression.first
            "lambda visibility does not match its expected type")
  | [], Lossless.Goal -> (
      match solve with
      | None -> fail expression.first "unsolved goal"
      | Some solve -> (
          let names =
            List.map (Option.map (Intern.spelling context.names)) locals
          in
          match solve expected names expression with
          | Some term -> term
          | None -> fail expression.first "unsolved goal"))
  | [], _ -> lower context locals depth expression
  | parameter :: rest, _ -> (
      match Typing.visibility expected with
      | Some Typing.Implicit
        when Lossless.pattern_visibility parameter = Lossless.Explicit ->
          Typing.Lam
            ( Typing.Implicit,
              body context solve (Typing.enter expected) (None :: locals)
                (depth + 1) parameters expression )
      | Some required
        when required = visibility (Lossless.pattern_visibility parameter) ->
          Typing.Lam
            ( required,
              body context solve (Typing.enter expected)
                (bind_pattern context locals parameter)
                (depth + 1) rest expression )
      | Some _ ->
          fail expression.first
            "function parameter visibility does not match its type"
      | None -> fail expression.first "too many function parameters")

let cases context solve expected (declaration : Lossless.definition) =
  let plan =
    try Typing.split expected
    with Typing.Error error ->
      fail declaration.signature.first (Typing.error_message error)
  in
  let cursors = Array.of_list plan.branches in
  let branches = Array.make (Array.length cursors) None in
  let self = symbol context declaration.name in
  let compile parameters expression =
    let first, rest =
      match parameters with
      | first :: rest -> (first, rest)
      | [] ->
          fail expression.Lossless.first
            "a constructor clause requires a pattern"
    in
    let token = Lossless.pattern_name first in
    if visibility (Lossless.pattern_visibility first) <> plan.visibility then
      fail token "constructor pattern visibility does not match its argument";
    let global =
      match known_constructor context token with
      | Some global -> global
      | None ->
          fail token
            "multiple clauses require a constructor split on the first argument"
    in
    let metadata = Typing.constructor context.typing global in
    if metadata.#datatype <> plan.datatype then
      fail token "constructor belongs to another datatype";
    if branches.(metadata.#ordinal) <> None then
      fail token "overlapping constructor clause";
    let arguments =
      match first with
      | Lossless.Name_pattern _ -> []
      | Lossless.Apply_pattern { arguments; _ } -> arguments
    in
    let rec fields field cursor locals hypotheses arguments =
      if field = metadata.#fields then (
        if arguments <> [] then fail token "too many constructor field patterns";
        context.recursion <-
          Some
            { self; visibility = Lossless.pattern_visibility first; hypotheses };
        body context solve cursor locals 0 rest expression)
      else
        let info = Typing.field context.typing ~constructor:global field in
        let pattern, remaining =
          match arguments with
          | pattern :: remaining
            when visibility (Lossless.pattern_visibility pattern)
                 = info.#visibility ->
              (Some pattern, remaining)
          | _ when info.#visibility = Typing.Implicit -> (None, arguments)
          | _ -> fail token "missing or mismatched constructor field pattern"
        in
        let locals =
          match pattern with
          | None -> None :: locals
          | Some pattern -> bind_pattern context locals pattern
        in
        let child_level = Typing.locals cursor in
        let cursor = Typing.enter cursor in
        let continue =
          if info.#recursive then
            let hypothesis_level = Typing.locals cursor in
            Typing.Lam
              ( Typing.Explicit,
                fields (field + 1) (Typing.enter cursor) (None :: locals)
                  ((child_level, hypothesis_level) :: hypotheses)
                  remaining )
          else fields (field + 1) cursor locals hypotheses remaining
        in
        Typing.Lam (info.#visibility, continue)
    in
    branches.(metadata.#ordinal) <-
      Some (fields 0 cursors.(metadata.#ordinal) [ None ] [] arguments)
  in
  compile declaration.parameters declaration.body;
  List.iter
    (fun (clause : Lossless.clause) -> compile clause.parameters clause.body)
    declaration.additional_clauses;
  let branches =
    Array.to_list
      (Array.map
         (function
           | Some branch -> branch
           | None ->
               fail declaration.name
                 "constructor clauses do not cover the datatype")
         branches)
  in
  Typing.Lam
    ( plan.visibility,
      Typing.Elim
        {
          datatype = plan.datatype;
          universe = plan.universe;
          motive = plan.motive;
          branches;
          scrutinee = Typing.Var 0;
        } )

let reserve context token =
  if Option.is_some (sort_spelling context.tokens token) then
    fail token "a default sort name cannot be redefined at module scope";
  let name = symbol context token in
  let index = slot context name in
  if context.globals.(index) <> -1 then fail token "duplicate declaration";
  context.globals.(index) <- -2;
  index

let definition context typing solve (declaration : Lossless.definition) =
  context.recursion <- None;
  let index = reserve context declaration.name in
  let annotation = lower context [] 0 declaration.signature in
  let expected =
    try Typing.prepare typing annotation
    with Typing.Error error ->
      fail declaration.signature.first (Typing.error_message error)
  in
  let term =
    let first_is_constructor =
      match declaration.parameters with
      | first :: _ ->
          Option.is_some
            (known_constructor context (Lossless.pattern_name first))
      | [] -> false
    in
    if declaration.additional_clauses <> [] || first_is_constructor then
      cases context solve expected declaration
    else
      body context solve expected [] 0 declaration.parameters declaration.body
  in
  context.recursion <- None;
  let global =
    try Typing.define_prepared expected ~body:term
    with Typing.Error error ->
      fail declaration.body.first (Typing.error_message error)
  in
  context.globals.(index) <- global

let datatype context typing (declaration : Lossless.datatype) =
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
      (fun (constructor : Lossless.constructor) ->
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
             (fun ((constructor : Lossless.constructor), _) ->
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
      typing;
      tokens = Lossless.tokens file;
      names = Intern.create ~capacity:100_000;
      globals = [||];
      recursion = None;
    }
  in
  List.iter
    (function
      | Lossless.Definition declaration ->
          definition context typing solve declaration
      | Lossless.Datatype declaration -> datatype context typing declaration)
    (Lossless.declarations file);
  { typing; declarations = Typing.globals typing }
