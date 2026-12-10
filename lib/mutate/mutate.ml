open Parsetree

type span = { start : int; stop : int }

type kind =
  | Flip
  | Literal of string
  | Skip_call
  | Binary of { left : span; right : span; operator : string; other : string }
  | Drop_right of { left : span; right : span; conjunction : bool }

type site = {
  id : int;
  span : span;
  kind : kind;
  line : int;
  column : int;
  description : string;
}

exception Syntax_error of string

(* Each operator is replaced by its nearest neighbour, which keeps the operand
   types; the replacement resolves in the same scope as the original. *)
let neighbours =
  [
    ("<", "<=");
    ("<=", "<");
    (">", ">=");
    (">=", ">");
    ("=", "<>");
    ("<>", "=");
    ("==", "!=");
    ("!=", "==");
    ("+", "-");
    ("-", "+");
  ]

let span_of (location : Location.t) =
  { start = location.loc_start.pos_cnum; stop = location.loc_end.pos_cnum }

let marked attributes =
  List.exists
    (fun (attribute : attribute) ->
      String.equal attribute.attr_name.txt "no_mutation")
    attributes

let rec last_name : Longident.t -> string = function
  | Lident name -> name
  | Ldot (_, name) -> name.txt
  | Lapply (_, right) -> last_name right.txt

let sites ~first source =
  let lexbuf = Lexing.from_string source in
  let structure =
    try Parse.implementation lexbuf
    with error ->
      raise
        (Syntax_error
           (Printf.sprintf "line %d: %s" lexbuf.lex_curr_p.pos_lnum
              (Printexc.to_string error)))
  in
  let found = ref [] in
  let capacities = Hashtbl.create 16 in
  let add (expression : expression) kind description =
    let location = expression.pexp_loc in
    if not location.loc_ghost then
      found :=
        {
          id = 0;
          span = span_of location;
          kind;
          line = location.loc_start.pos_lnum;
          column = location.loc_start.pos_cnum - location.loc_start.pos_bol;
          description;
        }
        :: !found
  in
  let operand (expression : expression) = span_of expression.pexp_loc in
  let expr (iterator : Ast_iterator.iterator) (expression : expression) =
    let assert_false =
      match expression.pexp_desc with
      | Pexp_assert
          { pexp_desc = Pexp_construct ({ txt = Lident "false"; _ }, None); _ }
        ->
          true
      | _ -> false
    in
    (* [assert false] has any type only while its argument is the literal. *)
    if (not assert_false) && not (marked expression.pexp_attributes) then (
      (match expression.pexp_desc with
      | Pexp_constant { pconst_desc = Pconst_integer (text, None); _ } -> (
          match int_of_string_opt text with
          | Some value
            when (not (Hashtbl.mem capacities expression.pexp_loc.loc_start))
                 && value < max_int ->
              let other = string_of_int (value + 1) in
              add expression (Literal other)
                (Printf.sprintf "%s -> %s" text other)
          | _ -> ())
      | Pexp_construct ({ txt = Lident (("true" | "false") as name); _ }, None)
        ->
          add expression Flip (name ^ " flipped")
      | Pexp_apply
          ( { pexp_desc = Pexp_ident { txt = Lident "not"; _ }; _ },
            [ (Nolabel, _) ] ) ->
          add expression Flip "not removed"
      | Pexp_apply
          ( { pexp_desc = Pexp_ident { txt = Lident operator; _ }; _ },
            [ (Nolabel, left); (Nolabel, right) ] ) -> (
          match operator with
          | "&&" | "||" ->
              add expression
                (Drop_right
                   {
                     left = operand left;
                     right = operand right;
                     conjunction = String.equal operator "&&";
                   })
                ("right operand of " ^ operator ^ " dropped")
          | _ -> (
              match List.assoc_opt operator neighbours with
              | Some other ->
                  add expression
                    (Binary
                       {
                         left = operand left;
                         right = operand right;
                         operator;
                         other;
                       })
                    (Printf.sprintf "%s -> %s" operator other)
              | None -> ()))
      | Pexp_apply ({ pexp_desc = Pexp_ident { txt = name; _ }; _ }, arguments)
        when List.mem (last_name name) [ "create"; "make" ] ->
          List.iter
            (fun (_, (argument : expression)) ->
              Hashtbl.replace capacities argument.pexp_loc.loc_start ())
            arguments
      | Pexp_ifthenelse (condition, _, _)
        when not (marked condition.pexp_attributes) ->
          add condition Flip "condition negated"
      | Pexp_sequence (({ pexp_desc = Pexp_apply _; _ } as call), _)
        when not (marked call.pexp_attributes) ->
          add call Skip_call "call skipped"
      | _ -> ());
      Ast_iterator.default_iterator.expr iterator expression)
  in
  let value_binding (iterator : Ast_iterator.iterator) binding =
    if not (marked binding.pvb_attributes) then
      Ast_iterator.default_iterator.value_binding iterator binding
  in
  let iterator =
    {
      Ast_iterator.default_iterator with
      expr;
      value_binding;
      attribute = (fun _ _ -> ());
      attributes = (fun _ _ -> ());
    }
  in
  iterator.structure iterator structure;
  (* Discovery visits an outer site before the sites inside it; a stable sort
     by position keeps that order for sites that share a start. *)
  List.rev !found
  |> List.stable_sort (fun left right ->
         match Int.compare left.span.start right.span.start with
         | 0 -> Int.compare right.span.stop left.span.stop
         | order -> order)
  |> List.mapi (fun index site -> { site with id = first + index })

type instrumented = { text : string; regions : (int * span) list }

let inside outer inner = outer.start <= inner.start && inner.stop <= outer.stop

(* Keep sites that nest: each lies wholly inside or wholly after the sites
   before it. *)
let nested sites =
  let rec go stack kept = function
    | [] -> List.rev kept
    | site :: rest -> (
        let stack =
          List.filter (fun open_ -> site.span.start < open_.stop) stack
        in
        let operands_inside =
          match site.kind with
          | Binary { left; right; _ } | Drop_right { left; right; _ } ->
              inside site.span left && inside site.span right
              && left.stop <= right.start
          | _ -> true
        in
        match stack with
        | open_ :: _ when not (inside open_ site.span) -> go stack kept rest
        | _ when not operands_inside -> go stack kept rest
        | _ -> go (site.span :: stack) (site :: kept) rest)
  in
  go [] [] sites

let prelude =
  "let __agx_mutant =\n\
  \  match Stdlib.Sys.getenv_opt \"AGX_MUTANT\" with\n\
  \  | Some text -> Stdlib.Option.value (Stdlib.int_of_string_opt text) \
   ~default:(-1)\n\
  \  | None -> -1\n\n"

let instrument source sites =
  match nested sites with
  | [] -> { text = source; regions = [] }
  | sites ->
      (* The switch is defined on the line of the first structure item, before
         any code that may use it. Sites exist, so the source parses. *)
      let line_start =
        match Parse.implementation (Lexing.from_string source) with
        | item :: _ -> item.pstr_loc.loc_start.pos_bol
        | [] -> 0
      in
      let output = Buffer.create (2 * String.length source) in
      let regions = ref [] in
      let copy start stop =
        Buffer.add_substring output source start (stop - start)
      in
      let within span = List.filter (fun site -> inside span site.span) in
      let rec emit start stop sites =
        let rec loop cursor = function
          | [] -> copy cursor stop
          | site :: rest when site.span.start < cursor -> loop cursor rest
          | site :: rest ->
              copy cursor site.span.start;
              let contained, after =
                List.partition
                  (fun other -> other.span.start < site.span.stop)
                  rest
              in
              wrap site contained;
              loop site.span.stop after
        in
        loop start sites
      and wrap site contained =
        let begin_ = Buffer.length output in
        let text = Buffer.add_string output in
        let active () =
          text (Printf.sprintf "(Stdlib.Int.equal __agx_mutant %d)" site.id)
        in
        let part span =
          text "(";
          emit span.start span.stop (within span contained);
          text ")"
        in
        let whole () = part site.span in
        (match site.kind with
        | Flip ->
            (* A polymorphic comparison can narrow the condition's inferred
               OxCaml mode, even when the operands both have type bool. *)
            text "(Stdlib.not (Stdlib.Bool.equal ";
            whole ();
            text " ";
            active ();
            text "))"
        | Literal other ->
            text "(if ";
            active ();
            text (Printf.sprintf " then (%s) else " other);
            whole ();
            text ")"
        | Skip_call ->
            text "(if Stdlib.not ";
            active ();
            text " then ";
            whole ();
            text ")"
        | Binary { left; right; operator; other } ->
            text "(let __agx_right = ";
            part right;
            text " in let __agx_left = ";
            part left;
            text " in if ";
            active ();
            text
              (Printf.sprintf
                 " then __agx_left %s __agx_right else __agx_left %s \
                  __agx_right)"
                 other operator)
        | Drop_right { left; right; conjunction = true } ->
            text "(if ";
            part left;
            text " then ";
            part right;
            text " || ";
            active ();
            text " else false)"
        | Drop_right { left; right; conjunction = false } ->
            text "(if ";
            part left;
            text " then true else ";
            part right;
            text " && Stdlib.not ";
            active ();
            text ")");
        regions :=
          (site.id, { start = begin_; stop = Buffer.length output }) :: !regions
      in
      copy 0 line_start;
      Buffer.add_string output prelude;
      emit line_start (String.length source) sites;
      { text = Buffer.contents output; regions = !regions }
