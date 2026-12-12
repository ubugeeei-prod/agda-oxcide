open Concrete
open Cursor

type telescope_part =
  | Parameters of int * binding list
  | Local_declarations of int * declaration list

type parenthesized_declaration =
  | No_declaration
  | Telescope_declaration of int * declaration list
  | Let_atom of expr

let reflection_keyword cursor =
  word cursor "quote" || word cursor "quoteTerm" || word cursor "unquote"

(* [⦇] and [⦈] standing alone are idiom brackets, never names. *)
let closes_idiom cursor = kind cursor = Lex.Name && word cursor "⦈"

let closes_ascii_idiom cursor =
  kind cursor = Lex.Bar
  && raw_kind cursor (cursor.position + 1) = Lex.Right_paren
  && adjacent cursor cursor.position

let starts_ascii_idiom cursor =
  let bar = cursor.position + 1 in
  raw_kind cursor bar = Lex.Bar
  && adjacent cursor cursor.position
  &&
  match Lex.kind cursor.tokens (token_at cursor bar + 1) with
  | Lex.Right_paren | Lex.Whitespace | Lex.Newline -> true
  | _ -> false

let starts_atom cursor =
  match kind cursor with
  | Lex.Name -> not (closes_idiom cursor)
  | Lex.Underscore | Lex.Hole | Lex.Decimal | Lex.Natural | Lex.Negative
  | Lex.Exponent | Lex.String | Lex.Character | Lex.Left_paren | Lex.Left_brace
  | Lex.Left_instance | Lex.Dot ->
      true
  | Lex.Keyword -> word cursor "record" || reflection_keyword cursor
  | _ -> false

let starts_tail cursor =
  match kind cursor with
  | Lex.Lambda | Lex.Forall -> true
  | Lex.Keyword -> word cursor "let" || word cursor "do"
  | _ -> false

let starts_parenthesized cursor spelling =
  let keyword = cursor.position + 1 in
  kind cursor = Lex.Left_paren
  && raw_kind cursor keyword = Lex.Keyword
  && matches cursor keyword spelling

let binder_name cursor =
  match kind cursor with
  | Lex.Name | Lex.Underscore -> take cursor
  | _ -> fail cursor "expected a binder name"

let erased cursor =
  let at = take cursor in
  if not (word cursor "0" || word cursor "erased") then
    fail_at at "unsupported syntax: expected @0 or @erased";
  let annotation = take cursor in
  if cursor.first_erasure = None then cursor.first_erasure <- Some at;
  { at; annotation }

let optional_erasure cursor =
  if kind cursor = Lex.At then Some (erased cursor) else None

let hidden_open cursor =
  let position = cursor.position in
  let opening = kind cursor in
  ignore (take cursor);
  if
    opening = Lex.Left_instance
    || (adjacent cursor position && accept cursor Lex.Left_brace)
  then Instance
  else Implicit

let closes_group cursor visibility =
  match (visibility, kind cursor) with
  | Explicit, Lex.Right_paren
  | Implicit, Lex.Right_brace
  | Instance, (Lex.Right_instance | Lex.Right_brace) ->
      true
  | _ -> false

let close_group cursor = function
  | Explicit -> expect cursor Lex.Right_paren
  | Implicit -> expect cursor Lex.Right_brace
  | Instance ->
      if not (accept cursor Lex.Right_instance) then (
        expect cursor Lex.Right_brace;
        if not (adjacent cursor (cursor.position - 1)) then
          fail cursor "expected adjacent closing instance braces";
        expect cursor Lex.Right_brace)

(* [(x)]: a name alone in parentheses. Upstream Agda reads [(x y)] as a
   pattern, not as two binders. *)
let parenthesized_name cursor =
  (match raw_kind cursor (cursor.position + 1) with
  | Lex.Name | Lex.Underscore -> true
  | _ -> false)
  && raw_kind cursor (cursor.position + 2) = Lex.Right_paren

(* [(x {y} : A)], [{x : A}], and [{{x : A}}] only begin a telescope. *)
let at_typed_binding cursor =
  let pattern_end position =
    let depth = ref 1 in
    let current = ref (position + 1) in
    while !depth > 0 && raw_kind cursor !current <> Lex.End do
      (match raw_kind cursor !current with
      | Lex.Left_paren -> incr depth
      | Lex.Right_paren -> decr depth
      | _ -> ());
      incr current
    done;
    if !depth = 0 then !current else position
  in
  let rec names_end position =
    let current = ref position in
    while
      match raw_kind cursor !current with
      | Lex.Name | Lex.Underscore -> true
      | _ -> false
    do
      incr current
    done;
    match raw_kind cursor !current with
    | Lex.Left_paren ->
        let after = pattern_end !current in
        if after = !current then !current else names_end after
    | Lex.At
      when !current > position
           && raw_kind cursor (!current - 1) = Lex.Name
           && raw_kind cursor (!current + 1) = Lex.Left_paren ->
        let after = pattern_end (!current + 1) in
        if after = !current + 1 then !current else names_end after
    | _ -> !current
  in
  let rec groups_end ~mixed position =
    let ending = names_end position in
    if not mixed then ending
    else
      match raw_kind cursor ending with
      | Lex.Left_brace | Lex.Left_instance ->
          let unicode = raw_kind cursor ending = Lex.Left_instance in
          let opening = ending + 1 in
          let double =
            (not unicode)
            && raw_kind cursor opening = Lex.Left_brace
            && adjacent cursor ending
          in
          let first = if double then opening + 1 else opening in
          let last = names_end first in
          if last = first then ending
          else if
            (double || unicode) && raw_kind cursor last = Lex.Right_instance
          then groups_end ~mixed (last + 1)
          else if raw_kind cursor last <> Lex.Right_brace then ending
          else if double || unicode then
            if
              raw_kind cursor (last + 1) = Lex.Right_brace
              && adjacent cursor last
            then groups_end ~mixed (last + 2)
            else ending
          else groups_end ~mixed (last + 1)
      | _ -> ending
  in
  let rec attributes_end position =
    if raw_kind cursor position <> Lex.At then position
    else if raw_kind cursor (position + 1) = Lex.Left_paren then
      let after = pattern_end (position + 1) in
      if after = position + 1 then position else attributes_end after
    else attributes_end (position + 2)
  in
  let scan ~mixed position =
    let position = attributes_end position in
    let position =
      if
        (not mixed)
        && raw_kind cursor position = Lex.Name
        && raw_kind cursor (position + 1) = Lex.Equals
      then position + 2
      else position
    in
    let ending = groups_end ~mixed position in
    ending > position && raw_kind cursor ending = Lex.Colon
  in
  let after position =
    match raw_kind cursor position with
    | Lex.Left_paren -> scan ~mixed:true (position + 1)
    | Lex.Left_brace ->
        if
          raw_kind cursor (position + 1) = Lex.Left_brace
          && adjacent cursor position
        then scan ~mixed:false (position + 2)
        else scan ~mixed:false (position + 1)
    | Lex.Left_instance -> scan ~mixed:false (position + 1)
    | _ -> false
  in
  match kind cursor with
  | Lex.Dot -> adjacent cursor cursor.position && after (cursor.position + 1)
  | Lex.Left_paren | Lex.Left_brace | Lex.Left_instance -> after cursor.position
  | _ -> false

let qualified_name cursor =
  let first = take cursor in
  while
    raw_kind cursor cursor.position = Lex.Dot
    && adjacent cursor (cursor.position - 1)
    && adjacent cursor cursor.position
    &&
    match raw_kind cursor (cursor.position + 1) with
    | Lex.Name -> true
    | _ -> false
  do
    cursor.position <- cursor.position + 2
  done;
  (* [R.constructor]: a record's constructor by the keyword, last. *)
  if
    raw_kind cursor cursor.position = Lex.Dot
    && adjacent cursor (cursor.position - 1)
    && adjacent cursor cursor.position
    && raw_kind cursor (cursor.position + 1) = Lex.Keyword
    && matches cursor (cursor.position + 1) "constructor"
  then cursor.position <- cursor.position + 2;
  node cursor first Ident

let rec expression cursor =
  enter cursor;
  let result =
    match kind cursor with
    | Lex.Lambda -> lambda cursor
    | Lex.Forall -> forall cursor
    | Lex.At ->
        let erasure = erased cursor in
        let domain = application cursor in
        expect cursor Lex.Arrow;
        let codomain = expression cursor in
        node cursor erasure.at (Erased_arrow (erasure, domain, codomain))
    | Lex.Keyword when word cursor "let" -> let_in cursor
    | Lex.Keyword when word cursor "do" -> do_block cursor
    | _ -> (
        if at_typed_binding cursor then
          let first = token_at cursor cursor.position in
          let bindings = telescope cursor in
          pi_after cursor first telescope bindings
        else
          match parenthesized_declaration cursor with
          | Telescope_declaration (first, declarations) ->
              pi_with_locals cursor first telescope 1
                [ Local_declarations (first, declarations) ]
          | Let_atom first ->
              arrow_after cursor (application_after cursor first)
          | No_declaration -> arrow_after cursor (application cursor))
  in
  leave cursor;
  result

and arrow_after cursor left =
  if accept cursor Lex.Arrow then
    let right = expression cursor in
    node cursor left.first (Arrow (left, right))
  else left

and telescope cursor =
  let bindings = ref [] in
  while at_typed_binding cursor do
    bindings := typed_bindings cursor !bindings
  done;
  List.rev !bindings

(* Read the declarations once. An [in] continues an expression and a
   closing parenthesis continues the telescope outside it. *)
and parenthesized_declaration cursor =
  if starts_parenthesized cursor "open" then (
    let opening = take cursor in
    let declaration = cursor.declaration cursor in
    expect cursor Lex.Right_paren;
    match declaration.decl with
    | Open _ -> Telescope_declaration (opening, [ declaration ])
    | _ ->
        fail_at declaration.token "expected a module opening in the telescope")
  else if starts_parenthesized cursor "let" then (
    let opening = take cursor in
    enter cursor;
    enter cursor;
    let first = take cursor in
    let declarations = block cursor cursor.declaration in
    let result =
      if accept cursor Lex.Right_paren then
        Telescope_declaration (opening, declarations)
      else
        let inner = let_body cursor first declarations in
        expect cursor Lex.Right_paren;
        Let_atom (node cursor opening (Paren inner))
    in
    leave cursor;
    leave cursor;
    result)
  else No_declaration

and telescope_declaration cursor =
  match parenthesized_declaration cursor with
  | No_declaration -> None
  | Telescope_declaration (first, declarations) ->
      Some (Local_declarations (first, declarations))
  | Let_atom expression ->
      fail_at expression.first "expected a telescope binding"

and pi_after cursor first read_bindings bindings =
  match telescope_declaration cursor with
  | None ->
      if bindings = [] then fail cursor "a quantifier needs a binder";
      expect cursor Lex.Arrow;
      let body = expression cursor in
      node cursor first (Pi (bindings, body))
  | Some local ->
      let count, parts =
        if bindings = [] then (1, [ local ])
        else (2, [ local; Parameters (first, bindings) ])
      in
      pi_with_locals cursor first read_bindings count parts

and pi_with_locals cursor first read_bindings count reversed =
  let depth = cursor.depth in
  let rec collect count reversed =
    if count > cursor.max_depth - depth then raise Resource_exhausted;
    let start = token_at cursor cursor.position in
    let bindings = read_bindings cursor in
    let count, reversed =
      if bindings = [] then (count, reversed)
      else (count + 1, Parameters (start, bindings) :: reversed)
    in
    match telescope_declaration cursor with
    | Some local -> collect (count + 1) (local :: reversed)
    | None -> (count, reversed)
  in
  let count, parts = collect count reversed in
  if count > cursor.max_depth - depth then raise Resource_exhausted;
  expect cursor Lex.Arrow;
  cursor.depth <- depth + count - 1;
  let body = expression cursor in
  cursor.depth <- depth;
  let expression =
    List.fold_left
      (fun body -> function
        | Parameters (first, bindings) ->
            node cursor first (Pi (bindings, body))
        | Local_declarations (first, declarations) ->
            node cursor first (Let (declarations, body)))
      body parts
  in
  { expression with first }

and typed_bindings cursor reversed =
  let irrelevant = accept cursor Lex.Dot in
  let visibility =
    match kind cursor with
    | Lex.Left_paren ->
        ignore (take cursor);
        Explicit
    | Lex.Left_brace | Lex.Left_instance -> hidden_open cursor
    | _ -> fail cursor "expected a binding"
  in
  let erasure, tactic = attributes cursor in
  if
    visibility <> Explicit
    && kind cursor = Lex.Name
    && raw_kind cursor (cursor.position + 1) = Lex.Equals
  then (
    let binding = named_binding cursor visibility in
    close_group cursor visibility;
    { binding with irrelevant; erasure; tactic } :: reversed)
  else ordinary_bindings cursor reversed visibility irrelevant erasure tactic

and ordinary_bindings cursor reversed visibility irrelevant erasure tactic =
  let append_names visibility names groups =
    if names = [] then groups else (visibility, List.rev names, None) :: groups
  in
  let rec group_names ~hidden visibility names groups =
    match kind cursor with
    | Lex.Colon when not hidden -> append_names visibility names groups
    | (Lex.Right_brace | Lex.Right_instance) when hidden ->
        append_names visibility names groups
    | (Lex.Left_brace | Lex.Left_instance) when visibility = Explicit ->
        let groups = append_names visibility names groups in
        let inner = hidden_open cursor in
        let groups = group_names ~hidden:true inner [] groups in
        close_group cursor inner;
        group_names ~hidden visibility [] groups
    | Lex.Left_paren ->
        let pattern = Some (atom cursor) in
        let groups =
          (visibility, [], pattern) :: append_names visibility names groups
        in
        group_names ~hidden visibility [] groups
    | Lex.Name when raw_kind cursor (cursor.position + 1) = Lex.At ->
        let name = take cursor in
        ignore (take cursor);
        let pattern = Some (atom cursor) in
        let groups =
          (visibility, [ name ], pattern)
          :: append_names visibility names groups
        in
        group_names ~hidden visibility [] groups
    | _ -> group_names ~hidden visibility (binder_name cursor :: names) groups
  in
  let groups = group_names ~hidden:false visibility [] [] in
  ignore (take cursor);
  let type_ = expression cursor in
  close_group cursor visibility;
  let type_ = Some type_ in
  let prepend reversed (visibility, names, pattern) =
    {
      visibility;
      names;
      type_;
      irrelevant;
      erasure;
      tactic;
      pattern;
      local = None;
    }
    :: reversed
  in
  match groups with
  | [ group ] -> prepend reversed group
  | _ -> List.fold_left prepend reversed (List.rev groups)

(* [@0], [@erased], and [@(tactic t)] before the names of a binding or a
   field, in any order. *)
and attributes cursor =
  let erasure = ref None and tactic = ref None in
  while kind cursor = Lex.At do
    if
      raw_kind cursor (cursor.position + 1) = Lex.Left_paren
      && raw_kind cursor (cursor.position + 2) = Lex.Keyword
      && matches cursor (cursor.position + 2) "tactic"
    then (
      let at = take cursor in
      ignore (take cursor);
      ignore (take cursor);
      if Option.is_some !tactic then
        fail_at at "unsupported syntax: a second tactic attribute";
      let inner = expression cursor in
      expect cursor Lex.Right_paren;
      (* The attribute spans from its [@] to its closing parenthesis. *)
      tactic := Some (node cursor at (Paren inner)))
    else erasure := Some (erased cursor)
  done;
  (!erasure, !tactic)

(* Binders after a lambda or quantifier: names, hidden names, typed groups. *)
and binders ?(lambda_patterns = false) ?(stop_at_let = false) cursor =
  let bindings = ref [] in
  let running = ref true in
  while !running do
    if lambda_patterns && absurd_lambda_visibility cursor <> None then
      running := false
    else if at_typed_binding cursor then
      bindings := typed_bindings cursor !bindings
    else
      match kind cursor with
      | Lex.Name
        when lambda_patterns
             && raw_kind cursor (cursor.position + 1) = Lex.At
             && raw_kind cursor (cursor.position + 2) = Lex.Left_paren ->
          (* [λ p@(a , b) → …] names the argument and takes it apart. *)
          let name = take cursor in
          ignore (take cursor);
          let binding = pattern_binding cursor Explicit in
          bindings := { binding with names = [ name ] } :: !bindings
      | Lex.Name | Lex.Underscore ->
          bindings :=
            free_binding cursor Explicit ~irrelevant:false None :: !bindings
      | Lex.Left_brace | Lex.Left_instance ->
          let visibility = hidden_open cursor in
          bindings :=
            free_group ~lambda_patterns cursor visibility ~irrelevant:false
              !bindings
      | Lex.Dot -> (
          ignore (take cursor);
          match kind cursor with
          | Lex.Name | Lex.Underscore ->
              bindings :=
                free_binding cursor Explicit ~irrelevant:true None :: !bindings
          | Lex.Left_paren ->
              ignore (take cursor);
              bindings := free_group cursor Explicit ~irrelevant:true !bindings
          | Lex.Left_brace | Lex.Left_instance ->
              let visibility = hidden_open cursor in
              bindings :=
                free_group cursor visibility ~irrelevant:true !bindings
          | _ -> fail cursor "expected an irrelevant binder")
      | Lex.Left_paren when raw_kind cursor (cursor.position + 1) = Lex.At ->
          ignore (take cursor);
          bindings := free_group cursor Explicit ~irrelevant:false !bindings
      | Lex.Left_paren when matches cursor (cursor.position + 1) "open" ->
          (* [(open M e)]: left to the module header, which knows
             declarations. *)
          running := false
      | Lex.Left_paren when stop_at_let && starts_parenthesized cursor "let" ->
          running := false
      | Lex.Left_paren when lambda_patterns ->
          bindings := pattern_binding cursor Explicit :: !bindings
      | Lex.Left_paren when parenthesized_name cursor ->
          (* [∀ (x) → B] binds [x] like [∀ x → B]. *)
          ignore (take cursor);
          bindings := free_group cursor Explicit ~irrelevant:false !bindings
      | Lex.Left_paren -> unsupported cursor "pattern-matching binder"
      | _ -> running := false
  done;
  List.rev !bindings

and free_binding cursor visibility ~irrelevant erasure =
  {
    visibility;
    names = [ binder_name cursor ];
    type_ = None;
    irrelevant;
    erasure;
    tactic = None;
    pattern = None;
    local = None;
  }

(* A lambda binder that takes its argument apart: [λ (a , b) → …]. *)
and pattern_binding cursor visibility =
  let pattern = atom cursor in
  {
    visibility;
    names = [];
    type_ = None;
    irrelevant = false;
    erasure = None;
    tactic = None;
    pattern = Some pattern;
    local = None;
  }

and named_binding cursor visibility =
  let argument = take cursor in
  ignore (take cursor);
  let name = binder_name cursor in
  let form =
    if Lex.kind cursor.tokens name = Lex.Underscore then Underscore else Ident
  in
  spend cursor;
  spend cursor;
  let inner = { first = name; last = name; form } in
  (* [λ {A = X : T} → …] also gives the binder's type. *)
  let type_ =
    if accept cursor Lex.Colon then Some (expression cursor) else None
  in
  {
    visibility;
    names = [ name ];
    type_;
    irrelevant = false;
    erasure = None;
    tactic = None;
    (* The argument's name and the binder, for the checker to match. *)
    pattern =
      Some { first = argument; last = name; form = Named (argument, inner) };
    local = None;
  }

and free_group ?(lambda_patterns = false) cursor visibility ~irrelevant bindings
    =
  let erasure, tactic = attributes cursor in
  let rec read bindings =
    if closes_group cursor visibility then bindings
    else if
      lambda_patterns && (not irrelevant) && erasure = None
      && kind cursor = Lex.Left_paren
    then read (pattern_binding cursor visibility :: bindings)
    else if
      (not irrelevant) && erasure = None && tactic = None
      && visibility <> Explicit
      && kind cursor = Lex.Name
      && raw_kind cursor (cursor.position + 1) = Lex.Equals
    then
      (* [λ {A = X} → …] binds the hidden argument named [A] as [X]; it
         stands alone in its braces. *)
      named_binding cursor visibility :: bindings
    else
      read
        ({ (free_binding cursor visibility ~irrelevant erasure) with tactic }
        :: bindings)
  in
  let group = read bindings in
  close_group cursor visibility;
  if group == bindings then fail cursor "expected a hidden binder name";
  group

and forall cursor =
  let first = take cursor in
  let quantified = binders ~stop_at_let:true ~lambda_patterns:false in
  let bindings = quantified cursor in
  pi_after cursor first quantified bindings

and extended_lambda_follows cursor =
  (* A colon at the top level starts a hidden binder's type. Otherwise a
     clause has a top-level arrow or contains an absurd pattern, which may
     be nested inside a constructor pattern. *)
  let depth = ref 0 in
  let position = ref (cursor.position + 1) in
  let found = ref false in
  let running = ref true in
  while !running && not !found do
    (match raw_kind cursor !position with
    | Lex.End -> running := false
    | Lex.Colon when !depth = 0 -> running := false
    | Lex.Left_paren when raw_kind cursor (!position + 1) = Lex.Right_paren ->
        found := true
    | Lex.Left_paren | Lex.Left_brace -> incr depth
    | Lex.Right_paren -> decr depth
    | Lex.Left_instance -> depth := !depth + 2
    | Lex.Right_instance -> depth := !depth - 2
    | Lex.Right_brace -> if !depth = 0 then running := false else decr depth
    | Lex.Arrow -> if !depth = 0 then found := true
    | _ -> ());
    incr position
  done;
  !found

and lambda_clause cursor ~closing =
  let patterns = ref [] in
  while starts_atom cursor do
    patterns := atom cursor :: !patterns
  done;
  if !patterns = [] then fail cursor "expected a lambda clause pattern";
  (* An absurd clause has no arrow. In a [λ where] block it also ends where
     an enclosing delimiter closes the layout, as in [(λ where ())]. *)
  let ends_clause () =
    match kind cursor with
    | Lex.Semicolon | Lex.End -> true
    | Lex.Right_paren | Lex.Right_brace | Lex.Right_instance ->
        closing = Lex.End || kind cursor = closing
    | other -> other = closing
  in
  let body =
    if accept cursor Lex.Arrow then Some (expression cursor)
    else if ends_clause () then None
    else fail cursor "expected a lambda clause arrow"
  in
  { patterns = List.rev !patterns; body }

and lambda cursor =
  let first = take cursor in
  let erasure = optional_erasure cursor in
  (* On an absurd lambda every attribute is ignored. A lambda with
     clauses keeps the first one and warns once for the rest. *)
  let rec more reversed =
    match optional_erasure cursor with
    | Some quantity -> more (quantity.at :: reversed)
    | None -> List.rev reversed
  in
  let extras = if erasure = None then [] else more [] in
  let repeated () =
    match extras with
    | [] -> ()
    | token :: _ ->
        cursor.ignored_attributes <-
          Repeated_erasure token :: cursor.ignored_attributes
  in
  if kind cursor = Lex.Left_brace && extended_lambda_follows cursor then (
    repeated ();
    ignore (take cursor);
    let clauses = ref [ lambda_clause cursor ~closing:Lex.Right_brace ] in
    while accept cursor Lex.Semicolon do
      clauses := lambda_clause cursor ~closing:Lex.Right_brace :: !clauses
    done;
    expect cursor Lex.Right_brace;
    node cursor first (Ext_lambda (erasure, List.rev !clauses)))
  else if accept_keyword cursor "where" then (
    repeated ();
    let clauses = block cursor (lambda_clause ~closing:Lex.End) in
    if clauses = [] then fail cursor "expected lambda clauses";
    node cursor first (Ext_lambda (erasure, clauses)))
  else if
    kind cursor = Lex.Left_paren
    && raw_kind cursor (cursor.position + 1) = Lex.Right_paren
  then (
    Option.iter
      (fun quantity ->
        List.iter
          (fun token ->
            cursor.ignored_attributes <-
              Absurd_attribute token :: cursor.ignored_attributes)
          (quantity.at :: extras))
      erasure;
    ignore (take cursor);
    ignore (take cursor);
    node cursor first (Absurd_lambda Explicit))
  else if erasure <> None then
    fail cursor "an erased pattern-matching lambda needs clauses"
  else if
    kind cursor = Lex.Left_brace
    && raw_kind cursor (cursor.position + 1) = Lex.Right_brace
  then (
    ignore (take cursor);
    ignore (take cursor);
    node cursor first (Absurd_lambda Implicit))
  else
    let bindings = binders ~lambda_patterns:true cursor in
    if bindings = [] then fail cursor "a lambda needs a binder";
    (* [λ x ()] binds [x] and is then absurd in its next argument. *)
    let body =
      match absurd_lambda_visibility cursor with
      | Some visibility ->
          let absurd = take cursor in
          ignore (take cursor);
          node cursor absurd (Absurd_lambda visibility)
      | None ->
          expect cursor Lex.Arrow;
          expression cursor
    in
    node cursor first (Lambda (bindings, body))

and absurd_lambda_visibility cursor =
  let closes delimiter = raw_kind cursor (cursor.position + 1) = delimiter in
  match kind cursor with
  | Lex.Left_paren when closes Lex.Right_paren -> Some Explicit
  | Lex.Left_brace when closes Lex.Right_brace -> Some Implicit
  | _ -> None

and let_in cursor =
  let first = take cursor in
  let declarations = block cursor cursor.declaration in
  let_body cursor first declarations

and let_body cursor first declarations =
  if not (accept_keyword cursor "in") then fail cursor "expected in";
  let body = expression cursor in
  node cursor first (Let (declarations, body))

and do_block cursor =
  let first = take cursor in
  if kind cursor = Lex.Left_brace then
    unsupported cursor "explicit braces in a do block";
  let depth = cursor.depth in
  (* Each preceding statement introduces a continuation around the rest
     of the block. Keep that depth in force when parsing a nested block. *)
  let statement cursor =
    let statement = do_statement cursor in
    cursor.depth <- cursor.depth + 1;
    statement
  in
  let statements = block cursor statement in
  cursor.depth <- depth;
  let rec visible_absurd pattern =
    match pattern.form with
    | Absurd -> true
    | Paren inner | As (_, inner) -> visible_absurd inner
    | _ -> false
  in
  match List.rev statements with
  | Do_then result :: statements ->
      node cursor first (Do (List.rev statements, Do_result result))
  | Do_match { pattern; arrow; value; alternatives = [] } :: statements
    when visible_absurd pattern ->
      node cursor first
        (Do (List.rev statements, Do_absurd { pattern; arrow; value }))
  | (Do_bind { arrow; _ } | Do_match { arrow; _ }) :: _ ->
      fail_at arrow "a do block must end with an expression or an absurd match"
  | Do_let (token, _) :: _ ->
      fail_at token "a do block must end with an expression or an absurd match"
  | [] -> fail cursor "a do block needs a statement"

and do_statement cursor =
  if keyword cursor "let" then
    let first = take cursor in
    let declarations = block cursor cursor.declaration in
    if keyword cursor "in" then
      (* [let ds in e] is an ordinary expression statement. *)
      Do_then (let_body cursor first declarations)
    else (
      if declarations = [] then fail cursor "expected a declaration";
      Do_let (first, declarations))
  else do_statement_after_let cursor

and do_statement_after_let cursor =
  let statement = do_bind cursor in
  if keyword cursor "where" then (
    let where = take cursor in
    (* Each alternative matches the one bound value: [suc k → e] is the
       pattern [suc k], not two arguments. *)
    let alternative cursor =
      match lambda_clause cursor ~closing:Lex.End with
      | { patterns = first :: _ :: _ as atoms; body } ->
          let last = List.nth atoms (List.length atoms - 1) in
          spend cursor;
          {
            patterns =
              [
                { first = first.first; last = last.last; form = Raw_app atoms };
              ];
            body;
          }
      | clause -> clause
    in
    let alternatives = block cursor alternative in
    if alternatives = [] then fail cursor "expected lambda clauses";
    match statement with
    | Do_bind { name; arrow; value } ->
        let form =
          if Lex.kind cursor.tokens name = Lex.Underscore then Underscore
          else Ident
        in
        spend cursor;
        let pattern = { first = name; last = name; form } in
        Do_match { pattern; arrow; value; alternatives }
    | Do_match bind -> Do_match { bind with alternatives }
    | Do_then _ | Do_let _ ->
        fail_at where "a where block in a do block needs a bind")
  else statement

and do_bind cursor =
  let statement = expression cursor in
  let arrow (expr : expr) =
    expr.first = expr.last
    &&
    let tokens = cursor.tokens in
    Lex.matches tokens expr.first "←" || Lex.matches tokens expr.first "<-"
  in
  let bound_value (separator : expr) = function
    | [] -> fail_at separator.first "a do bind needs an expression"
    | [ value ] -> value
    | first :: _ as rest -> node cursor first.first (Raw_app rest)
  in
  match statement.form with
  | Raw_app atoms -> (
      match List.find_opt arrow atoms with
      | None -> Do_then statement
      | Some separator -> (
          match atoms with
          | { first = name; last; form = Ident | Underscore }
            :: delimiter :: rest
            when name = last && delimiter == separator ->
              Do_bind
                {
                  name;
                  arrow = separator.first;
                  value = bound_value separator rest;
                }
          | first :: _ when first != separator ->
              let rec split pattern = function
                | atom :: rest when atom == separator -> (List.rev pattern, rest)
                | atom :: rest -> split (atom :: pattern) rest
                | [] -> (List.rev pattern, [])
              in
              let pattern, rest = split [] atoms in
              let pattern =
                match pattern with
                | [ pattern ] -> pattern
                | _ ->
                    let last = List.nth pattern (List.length pattern - 1) in
                    spend cursor;
                    {
                      first = first.first;
                      last = last.last;
                      form = Raw_app pattern;
                    }
              in
              Do_match
                {
                  pattern;
                  arrow = separator.first;
                  value = bound_value separator rest;
                  alternatives = [];
                }
          | _ -> fail_at separator.first "a do bind needs a pattern"))
  | _ -> Do_then statement

and application cursor =
  if starts_tail cursor then expression cursor
  else if not (starts_atom cursor) then fail cursor "expected an expression"
  else application_after cursor (atom cursor)

and application_after cursor first =
  if not (starts_atom cursor || starts_tail cursor) then first
  else
    let atoms = ref [ first ] in
    let running = ref true in
    while !running do
      if starts_atom cursor then atoms := atom cursor :: !atoms
      else if starts_tail cursor then (
        atoms := expression cursor :: !atoms;
        running := false)
      else running := false
    done;
    node cursor first.first (Raw_app (List.rev !atoms))

and atom cursor =
  enter cursor;
  let first = token_at cursor cursor.position in
  let result =
    match kind cursor with
    | Lex.Name when matches cursor cursor.position "⦇⦈" ->
        ignore (take cursor);
        node cursor first (Idiom [])
    | Lex.Name when word cursor "⦇" ->
        ignore (take cursor);
        idiom_branches cursor first ~ascii:false
    | Lex.Name when word cursor "…" ->
        (* Agda reserves […] as the spelling of [...]. *)
        ignore (take cursor);
        node cursor first Ellipsis
    | Lex.Name ->
        let name = qualified_name cursor in
        if kind cursor = Lex.At && name.first = name.last then (
          ignore (take cursor);
          let pattern = atom cursor in
          node cursor first (As (name.first, pattern)))
        else name
    | Lex.Underscore ->
        ignore (take cursor);
        node cursor first Underscore
    | Lex.Hole ->
        ignore (take cursor);
        node cursor first Question
    | Lex.Exponent ->
        ignore (take cursor);
        node cursor first Float
    | Lex.Decimal | Lex.Natural | Lex.Negative | Lex.String | Lex.Character ->
        let kind = kind cursor in
        ignore (take cursor);
        if
          fraction_follows cursor
          && (kind = Lex.Decimal
             || kind = Lex.Negative
                && String.for_all
                     (function '-' | '0' .. '9' -> true | _ -> false)
                     (Lex.text cursor.tokens first))
        then (
          (* [0.5]: the digits, the point, and the fraction. *)
          ignore (take cursor);
          ignore (take cursor);
          node cursor first Float)
        else node cursor first Literal
    | Lex.Left_paren when starts_ascii_idiom cursor ->
        ignore (take cursor);
        ignore (take cursor);
        if
          adjacent cursor (cursor.position - 1) && accept cursor Lex.Right_paren
        then node cursor first (Idiom [])
        else idiom_branches cursor first ~ascii:true
    | Lex.Left_paren ->
        ignore (take cursor);
        if accept cursor Lex.Right_paren then node cursor first Absurd
        else
          let inner = expression cursor in
          let inner =
            if accept cursor Lex.Equals then (
              let value = expression cursor in
              spend cursor;
              {
                first = inner.first;
                last = value.last;
                form = Equal (inner, value);
              })
            else inner
          in
          expect cursor Lex.Right_paren;
          node cursor first (Paren inner)
    | Lex.Left_brace | Lex.Left_instance ->
        let visibility = hidden_open cursor in
        let inner =
          if closes_group cursor visibility then
            { first; last = first; form = Absurd }
          else braced cursor
        in
        close_group cursor visibility;
        let form =
          if visibility = Instance then Double_braces inner else Braces inner
        in
        node cursor first form
    | Lex.Dot ->
        if
          raw_kind cursor (cursor.position + 1) = Lex.Dot
          && raw_kind cursor (cursor.position + 2) = Lex.Dot
          && adjacent cursor cursor.position
          && adjacent cursor (cursor.position + 1)
        then (
          cursor.position <- cursor.position + 3;
          node cursor first Ellipsis)
        else (
          ignore (take cursor);
          if not (starts_atom cursor) then fail cursor "expected a dotted term";
          let inner = atom cursor in
          node cursor first (Dot inner))
    | Lex.Keyword when word cursor "record" -> record cursor first
    | Lex.Keyword when reflection_keyword cursor ->
        ignore (take cursor);
        node cursor first Quote
    | _ -> fail cursor "expected an expression"
  in
  leave cursor;
  result

and idiom_branches cursor first ~ascii =
  let closes = if ascii then closes_ascii_idiom else closes_idiom in
  let expected =
    if ascii then "expected |) to close the idiom bracket"
    else "expected ⦈ to close the idiom bracket"
  in
  let rec needs_parens expression =
    match expression.form with
    | Lambda _ | Absurd_lambda _ | Ext_lambda _ | Pi _ | Let _ | Do _ -> true
    | Raw_app atoms -> List.exists needs_parens atoms
    | _ -> false
  in
  let rec gather reversed =
    let alternative = application cursor in
    let reversed = alternative :: reversed in
    if closes cursor then (
      ignore (take cursor);
      if ascii then ignore (take cursor);
      node cursor first (Idiom (List.rev reversed)))
    else if
      kind cursor = Lex.Bar
      && raw_kind cursor (cursor.position + 1) <> Lex.Right_paren
    then (
      if needs_parens alternative then
        fail cursor
          "parenthesize this expression before the next idiom alternative";
      ignore (take cursor);
      gather reversed)
    else fail cursor expected
  in
  gather []

and record cursor first =
  ignore (take cursor);
  let base =
    match kind cursor with
    | Lex.Left_brace -> None
    | Lex.Left_instance -> fail cursor "expected a record update base"
    | _ -> Some (atom cursor)
  in
  expect cursor Lex.Left_brace;
  let fields = ref [] in
  let modules = ref [] in
  while kind cursor <> Lex.Right_brace do
    if kind cursor <> Lex.Name then
      fail cursor "expected a record field or module name";
    (if raw_kind cursor (cursor.position + 1) = Lex.Equals then (
       let field = take cursor in
       expect cursor Lex.Equals;
       let value = expression cursor in
       fields := (field, value) :: !fields)
     else
       let name = qualified_name cursor in
       if kind cursor = Lex.Equals then
         fail_at name.first "expected an unqualified field name";
       if Option.is_some base then
         fail_at name.first "expected a field assignment in a record update";
       let arguments = module_arguments cursor in
       let directive = Directives.directive cursor in
       modules := { module_name = name; arguments; directive } :: !modules);
    if kind cursor <> Lex.Right_brace then expect cursor Lex.Semicolon
  done;
  ignore (take cursor);
  let fields = List.rev !fields in
  let form =
    match (base, !modules) with
    | Some original, _ -> Record_update (original, fields)
    | None, [] -> Record_expr fields
    | None, modules -> Record_from_modules (fields, List.rev modules)
  in
  node cursor first form

and braced cursor =
  let first = token_at cursor cursor.position in
  let inner = expression cursor in
  if kind cursor = Lex.Equals then
    match inner.form with
    | Ident when inner.first = inner.last ->
        ignore (take cursor);
        let value = expression cursor in
        node cursor first (Named (inner.first, value))
    | _ -> fail cursor "expected a named argument"
  else inner

and module_arguments cursor =
  let arguments = ref [] in
  while starts_atom cursor && not (word cursor "as") do
    arguments := atom cursor :: !arguments
  done;
  List.rev !arguments

and parameters cursor =
  (* Declaration telescopes also allow bare and hidden untyped names. A
     module's telescope continues after [(let open M e)]. *)
  binders ~stop_at_let:true cursor
