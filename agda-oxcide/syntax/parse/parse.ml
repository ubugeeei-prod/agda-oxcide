include Concrete
open Cursor
open Grammar
open Directives

let split_inversion cursor written ~missing =
  let arrow (expr : expr) =
    expr.first = expr.last
    && (Lex.matches cursor.tokens expr.first "←"
       || Lex.matches cursor.tokens expr.first "<-")
  in
  match written.form with
  | Raw_app atoms when List.exists arrow atoms ->
      let rec split before = function
        | separator :: after when arrow separator ->
            let application last = function
              | [ expression ] -> expression
              | first :: _ as atoms ->
                  spend cursor;
                  { first = first.first; last; form = Raw_app atoms }
              | [] -> fail_at separator.first missing
            in
            let last =
              match before with [] -> separator.first | last :: _ -> last.last
            in
            let pattern = application last (List.rev before) in
            (application written.last after, Some (pattern, separator.first))
        | atom :: rest -> split (atom :: before) rest
        | [] -> raise (Invalid_argument "inversion separator")
      in
      split [] atoms
  | _ when arrow written -> fail_at written.first missing
  | _ -> (written, None)

(* The telescope of a module: parameters, and between them [(open M e)] or
   [(let open M e)], which opens a module for the parameters after it and
   for the body. *)
let rec module_telescope cursor =
  let params = ref (parameters cursor) in
  let local declaration =
    {
      visibility = Explicit;
      names = [];
      type_ = None;
      irrelevant = false;
      erasure = None;
      pattern = None;
      local = Some declaration;
    }
  in
  let opening () =
    let first = take cursor in
    let name =
      if kind cursor = Lex.Name then qualified_name cursor
      else fail cursor "expected a module name"
    in
    let arguments = module_arguments cursor in
    let directive = directive cursor in
    { token = first; decl = Open { name; arguments; directive } }
  in
  let running = ref true in
  while !running do
    if
      kind cursor = Lex.Left_paren
      && matches cursor (cursor.position + 1) "open"
    then (
      ignore (take cursor);
      let opened = opening () in
      expect cursor Lex.Right_paren;
      params := !params @ [ local opened ] @ parameters cursor)
    else if starts_parenthesized cursor "let" then (
      ignore (take cursor);
      ignore (take cursor);
      let declarations = block cursor declaration in
      if declarations = [] then fail cursor "expected a module opening";
      expect cursor Lex.Right_paren;
      List.iter
        (fun declaration ->
          match declaration.decl with
          | Open _ -> ()
          | _ ->
              fail_at declaration.token
                "expected a module opening in the telescope")
        declarations;
      params := !params @ List.map local declarations @ parameters cursor)
    else running := false
  done;
  !params

and signatures cursor = block cursor declaration

and data cursor first =
  ignore (take cursor);
  let name = name cursor in
  let params = parameters cursor in
  let signature =
    if accept cursor Lex.Colon then Some (expression cursor) else None
  in
  let constructors =
    if keyword cursor "where" then (
      ignore (take cursor);
      Some (signatures cursor))
    else None
  in
  if signature = None && constructors = None then
    fail cursor "expected a datatype signature or definition";
  { token = first; decl = Data { name; params; signature; constructors } }

and record cursor first =
  ignore (take cursor);
  let name = name cursor in
  let params = parameters cursor in
  let signature =
    if accept cursor Lex.Colon then Some (expression cursor) else None
  in
  let body =
    if keyword cursor "where" then (
      ignore (take cursor);
      Some (block cursor declaration))
    else None
  in
  if signature = None && body = None then
    fail cursor "expected a record signature or definition";
  { token = first; decl = Record { name; params; signature; body } }

and module_ cursor first ~opened =
  ignore (take cursor);
  let name =
    match kind cursor with
    | Lex.Underscore ->
        ignore (take cursor);
        None
    | Lex.Name -> Some (qualified_name cursor)
    | _ -> fail cursor "expected a module name"
  in
  let params = module_telescope cursor in
  if accept cursor Lex.Equals then
    let name =
      match name with
      | Some name when name.first = name.last -> name.first
      | _ -> fail cursor "a module alias needs an unqualified name"
    in
    let target = application cursor in
    let directive = directive cursor in
    {
      token = first;
      decl = Module_alias { opened; name; params; target; directive };
    }
  else (
    if opened then fail cursor "expected a module application";
    if not (keyword cursor "where") then fail cursor "expected module where";
    ignore (take cursor);
    let body = block cursor declaration in
    { token = first; decl = Module { name; params; body } })

and fixity cursor first associativity =
  ignore (take cursor);
  let level = fixity_level cursor first in
  let names = ref [] in
  while kind cursor = Lex.Name do
    names := take cursor :: !names
  done;
  if !names = [] then fail cursor "expected an operator name";
  {
    token = first;
    decl = Fixity { associativity; level; names = List.rev !names };
  }

and clause_or_signature ?(erasure = None) cursor first =
  let lhs = application cursor in
  if kind cursor = Lex.Colon then (
    ignore (take cursor);
    (* A dotted name declares an irrelevant field or definition. *)
    let irrelevant = ref false in
    let visibility = ref Explicit in
    let rec declared (atom : expr) =
      match atom.form with
      | Ident when atom.first = atom.last -> [ atom.first ]
      | Underscore -> [ atom.first ]
      | Dot ({ form = Ident | Braces _ | Double_braces _; _ } as inner) ->
          irrelevant := true;
          declared inner
      (* [{x y} : A] and [{{x}} : A] declare hidden and instance fields. *)
      | Braces inner ->
          visibility := Implicit;
          hidden inner
      | Double_braces inner ->
          visibility := Instance;
          hidden inner
      | _ -> fail_at atom.first "expected a declared name"
    and hidden (inner : expr) =
      match inner.form with
      | Raw_app atoms -> List.concat_map declared atoms
      | _ -> declared inner
    in
    let names =
      match lhs.form with
      | Raw_app atoms -> List.concat_map declared atoms
      | _ -> declared lhs
    in
    let type_ = expression cursor in
    {
      token = first;
      decl =
        Signature
          {
            names;
            type_;
            irrelevant = !irrelevant;
            visibility = !visibility;
            erasure;
          };
    })
  else (
    Option.iter
      (fun annotation ->
        fail_at annotation.at "unsupported syntax: erasure on a clause")
      erasure;
    let with_patterns = ref [] in
    while accept cursor Lex.Bar do
      with_patterns := application cursor :: !with_patterns
    done;
    (* [rewrite p | q] and [rewrite p rewrite q] rewrite with [p], then
       with [q]. *)
    let rewrite_items () =
      let rewrites = ref [] in
      while keyword cursor "rewrite" do
        ignore (take cursor);
        rewrites := expression cursor :: !rewrites;
        while accept cursor Lex.Bar do
          rewrites := expression cursor :: !rewrites
        done
      done;
      List.rev !rewrites
    in
    let rewrites = if keyword cursor "rewrite" then rewrite_items () else [] in
    let using_ = ref [] in
    let using_binding () =
      let written = expression cursor in
      let value, pattern =
        split_inversion cursor written
          ~missing:"a using binding needs a pattern and an expression"
      in
      match pattern with
      | Some (pattern, _) -> using_ := (pattern, value) :: !using_
      | None -> fail_at written.first "a using binding needs a left arrow"
    in
    while keyword cursor "using" do
      ignore (take cursor);
      using_binding ();
      while accept cursor Lex.Bar do
        using_binding ()
      done
    done;
    let withs = ref [] in
    let ordinary = ref false in
    let depth = cursor.depth in
    while keyword cursor "with" do
      if !withs <> [] && not !ordinary then enter cursor;
      ignore (take cursor);
      let with_expression ~starts_group =
        let written = expression cursor in
        let expression, inversion =
          split_inversion cursor written
            ~missing:"an inline with needs a pattern and an expression"
        in
        let binder =
          if keyword cursor "in" then (
            ignore (take cursor);
            Some (name cursor))
          else None
        in
        (match inversion with
        | Some (_, arrow) when !ordinary ->
            fail_at arrow "an inline with item cannot follow an ordinary one"
        | None -> ordinary := true
        | Some _ -> ());
        { expression; binder; inversion; starts_group; rewrites_after = [] }
      in
      withs := with_expression ~starts_group:(!withs <> []) :: !withs;
      while accept cursor Lex.Bar do
        withs := with_expression ~starts_group:false :: !withs
      done;
      if (not !ordinary) && keyword cursor "rewrite" then
        match !withs with
        | final :: preceding ->
            withs :=
              { final with rewrites_after = rewrite_items () } :: preceding
        | [] -> fail cursor "expected an inline with item before rewrite"
    done;
    let rhs =
      if accept cursor Lex.Equals then Some (expression cursor) else None
    in
    let where_ =
      if keyword cursor "where" then (
        ignore (take cursor);
        let declarations =
          if
            keyword cursor "instance"
            && not (begins_line cursor cursor.position)
          then
            (* The instance declarations establish the layout after an inline
               keyword, which can be farther right than its contents. *)
            [ declaration cursor ]
          else block cursor declaration
        in
        Some (Local_where declarations))
      else if keyword cursor "module" then (
        let module_token = take cursor in
        let module_name =
          if accept cursor Lex.Underscore then None else Some (name cursor)
        in
        if not (keyword cursor "where") then fail cursor "expected module where";
        ignore (take cursor);
        let body = block cursor declaration in
        Some (Named_where { module_name; module_token; body }))
      else None
    in
    cursor.depth <- depth;
    {
      token = first;
      decl =
        Clause
          {
            lhs;
            with_patterns = List.rev !with_patterns;
            rewrites;
            using_ = List.rev !using_;
            withs = List.rev !withs;
            rhs;
            where_;
          };
    })

and declaration cursor =
  enter cursor;
  spend cursor;
  let first = token_at cursor cursor.position in
  let block_of kind =
    ignore (take cursor);
    { token = first; decl = Block (kind, block cursor declaration) }
  in
  let result =
    match kind cursor with
    | Lex.Pragma ->
        ignore (take cursor);
        { token = first; decl = Pragma }
    | Lex.At ->
        let erasure = erased cursor in
        clause_or_signature ~erasure:(Some erasure) cursor first
    | Lex.Keyword ->
        if word cursor "data" then data cursor first
        else if word cursor "record" then record cursor first
        else if word cursor "module" then module_ cursor first ~opened:false
        else if word cursor "open" then (
          ignore (take cursor);
          if keyword cursor "import" then import cursor first ~opened:true
          else if keyword cursor "module" then module_ cursor first ~opened:true
          else
            let name =
              if kind cursor = Lex.Name then qualified_name cursor
              else fail cursor "expected a module name"
            in
            let arguments = module_arguments cursor in
            let directive = directive cursor in
            { token = first; decl = Open { name; arguments; directive } })
        else if word cursor "import" then import cursor first ~opened:false
        else if word cursor "infix" then fixity cursor first Non
        else if word cursor "infixl" then fixity cursor first Left
        else if word cursor "infixr" then fixity cursor first Right
        else if word cursor "postulate" then block_of Postulate
        else if word cursor "primitive" then block_of Primitive
        else if word cursor "private" then block_of Private
        else if word cursor "abstract" then block_of Abstract
        else if word cursor "instance" then block_of Instance_block
        else if word cursor "mutual" then block_of Mutual
        else if word cursor "variable" then block_of Variable
        else if word cursor "field" then block_of Field
        else if word cursor "opaque" then block_of Opaque
        else if word cursor "macro" then block_of Macro
        else if word cursor "overlap" then block_of Overlap
        else if word cursor "unfolding" then (
          ignore (take cursor);
          let names = ref [] in
          while kind cursor = Lex.Name do
            names := qualified_name cursor :: !names
          done;
          if !names = [] then fail cursor "expected a name to unfold";
          { token = first; decl = Unfolding (List.rev !names) })
        else if word cursor "unquoteDecl" || word cursor "unquoteDef" then (
          ignore (take cursor);
          if keyword cursor "data" then unsupported cursor "unquoteDecl data";
          let names = ref [] in
          while kind cursor = Lex.Name do
            names := take cursor :: !names
          done;
          if !names = [] then fail cursor "expected a name to define";
          expect cursor Lex.Equals;
          let value = expression cursor in
          { token = first; decl = Unquote { names = List.rev !names; value } })
        else if word cursor "constructor" then (
          ignore (take cursor);
          { token = first; decl = Record_constructor (name cursor) })
        else if
          word cursor "inductive" || word cursor "coinductive"
          || word cursor "eta-equality"
          || word cursor "no-eta-equality"
        then { token = first; decl = Record_directive (take cursor) }
        else if word cursor "pattern" then (
          ignore (take cursor);
          if kind cursor = Lex.End then
            { token = first; decl = Record_directive first }
          else
            let name = name cursor in
            let parameters = ref [] in
            let running = ref true in
            while !running do
              match kind cursor with
              | Lex.Name -> parameters := (take cursor, Explicit) :: !parameters
              | Lex.Left_brace | Lex.Left_instance ->
                  let visibility = hidden_open cursor in
                  if kind cursor <> Lex.Name then
                    fail cursor "expected the name of a parameter";
                  let parameter = take cursor in
                  close_group cursor visibility;
                  parameters := (parameter, visibility) :: !parameters
              | _ -> running := false
            done;
            expect cursor Lex.Equals;
            let body = expression cursor in
            {
              token = first;
              decl =
                Pattern_synonym
                  { name; parameters = List.rev !parameters; body };
            })
        else if word cursor "syntax" then (
          ignore (take cursor);
          let name = name cursor in
          let arguments = ref [] in
          while kind cursor <> Lex.Equals do
            match kind cursor with
            | Lex.Name | Lex.Underscore ->
                arguments := Hole (take cursor) :: !arguments
            | Lex.Left_paren ->
                ignore (take cursor);
                expect cursor Lex.Lambda;
                let binders = ref [] in
                while kind cursor = Lex.Name || kind cursor = Lex.Underscore do
                  binders := take cursor :: !binders
                done;
                if !binders = [] then fail cursor "expected a binder name";
                expect cursor Lex.Arrow;
                if kind cursor <> Lex.Name then
                  fail cursor "expected the name of a hole";
                let body = take cursor in
                expect cursor Lex.Right_paren;
                arguments := Binding (List.rev !binders, body) :: !arguments
            | _ -> fail cursor "expected an argument of the syntax declaration"
          done;
          expect cursor Lex.Equals;
          let notation = ref [] in
          while kind cursor <> Lex.End && kind cursor <> Lex.Semicolon do
            notation := take cursor :: !notation
          done;
          if !notation = [] then fail cursor "expected a notation";
          {
            token = first;
            decl =
              Syntax
                {
                  name;
                  arguments = List.rev !arguments;
                  notation = List.rev !notation;
                };
          })
        else unsupported cursor ("declaration " ^ Lex.text cursor.tokens first)
    | Lex.End -> fail cursor "expected a declaration"
    | _ -> clause_or_signature cursor first
  in
  if
    kind cursor <> Lex.End
    && kind cursor <> Lex.Semicolon
    && raw_kind cursor cursor.position <> Lex.Right_brace
    && raw_kind cursor cursor.position <> Lex.Right_instance
    && raw_kind cursor cursor.position <> Lex.Right_paren
    && not (matches cursor cursor.position "in")
  then fail cursor "unexpected token after a declaration";
  leave cursor;
  result

and import cursor first ~opened =
  ignore (take cursor);
  let name =
    if kind cursor = Lex.Name then qualified_name cursor
    else fail cursor "expected a module name"
  in
  let arguments = module_arguments cursor in
  let alias =
    if word cursor "as" then (
      ignore (take cursor);
      match kind cursor with
      | Lex.Name -> Some (take cursor)
      | Lex.Underscore ->
          ignore (take cursor);
          None
      | _ -> fail cursor "expected a module alias")
    else None
  in
  let directive = directive cursor in
  { token = first; decl = Import { opened; name; arguments; alias; directive } }

let parse ?max_depth ?max_nodes tokens =
  if Lex.has_errors tokens then
    raise (Error { token = 0; message = "source contains lexical errors" });
  let cursor = cursor_of ?max_depth ?max_nodes tokens in
  cursor.declaration <- declaration;
  let leading = ref [] in
  (* Option pragmas and imports may precede the top-level module header. *)
  let header_follows () =
    raw_kind cursor cursor.position = Lex.Keyword
    && matches cursor cursor.position "module"
    &&
    let position = ref (cursor.position + 1) in
    let depth = ref 0 in
    let result = ref None in
    while !result = None do
      (match raw_kind cursor !position with
      | Lex.End -> result := Some false
      | Lex.Equals when !depth = 0 -> result := Some false
      | Lex.Left_paren | Lex.Left_brace -> incr depth
      | Lex.Right_paren | Lex.Right_brace -> decr depth
      | Lex.Left_instance -> depth := !depth + 2
      | Lex.Right_instance -> depth := !depth - 2
      | Lex.Keyword when !depth = 0 && matches cursor !position "where" ->
          result := Some true
      | _ -> ());
      incr position
    done;
    !result = Some true
  in
  let running = ref true in
  while !running do
    if cursor.position >= cursor.count || header_follows () then
      running := false
    else
      let leads =
        match raw_kind cursor cursor.position with
        | Lex.Pragma -> true
        | Lex.Keyword ->
            matches cursor cursor.position "open"
            || matches cursor cursor.position "import"
        | _ -> false
      in
      if leads then (
        cursor.indent <- column_at cursor cursor.position;
        cursor.item <- cursor.position;
        leading := declaration cursor :: !leading;
        cursor.indent <- 0;
        cursor.item <- -1)
      else running := false
  done;
  let file =
    if cursor.position < cursor.count && header_follows () then (
      cursor.item <- cursor.position;
      ignore (take cursor);
      let name =
        match raw_kind cursor cursor.position with
        | Lex.Name -> qualified_name cursor
        | Lex.Underscore ->
            let first = take cursor in
            { first; last = first; form = Underscore }
        | _ -> fail cursor "expected a module name"
      in
      cursor.item <- -1;
      cursor.indent <- 0;
      let params = module_telescope cursor in
      expect_word cursor "where";
      let body = block cursor declaration in
      {
        tokens;
        preamble = List.rev !leading;
        header = Some (name, params);
        declarations = body;
        first_erasure = cursor.first_erasure;
      })
    else
      let body =
        if cursor.position < cursor.count then block cursor declaration else []
      in
      {
        tokens;
        preamble = [];
        header = None;
        declarations = List.rev_append !leading body;
        first_erasure = cursor.first_erasure;
      }
  in
  if cursor.position < cursor.count then
    fail cursor "unexpected token after the module";
  file
