open Term

(* Display. Operators print in mixfix form when fully applied. *)
let subscript number =
  let digits = string_of_int number in
  String.concat ""
    (List.init (String.length digits) (fun index ->
         let digit = Char.code digits.[index] - Char.code '0' in
         Printf.sprintf "\xe2\x82%c" (Char.chr (0x80 + digit))))

let rec closed_level = function
  | Def id when id = level_zero -> Some 0
  | App (Def id, level) when id = level_suc ->
      Option.map (fun level -> level + 1) (closed_level level)
  | _ -> None

type precedence = Binder | Operator | Application | Atom
type projection_style = Prefix | Postfix

let path_application st term =
  match spine_view [] term with
  | Def id, _ :: _ :: _ :: _ :: _ :: _ :: _ -> (
      match (global st id).definition with
      | Primitive Path_apply -> true
      | _ -> false)
  | _ -> false

(* [meta_name] names a metavariable that stands for a named variable, such
   as a generalizable one, which is shown by its name alone. *)
let print ?(projections = Prefix) ?(meta_name = fun _ -> None) st names term =
  let buffer = Buffer.create 64 in
  let add text = Buffer.add_string buffer text in
  let fresh names name =
    let name = if name = "" then "_" else name in
    if name = "_" || not (List.mem name names) then name
    else
      let rec choose suffix =
        let candidate = name ^ subscript suffix in
        if List.mem candidate names then choose (suffix + 1) else candidate
      in
      choose 1
  in
  let named_meta term =
    match fst (spine_view [] term) with Meta id -> meta_name id | _ -> None
  in
  let rec go names precedence term =
    if Buffer.length buffer > 65536 then add "…"
    else
      match term with
      | Var index -> (
          match List.nth_opt names index with
          | Some name -> add name
          | None -> add ("@" ^ string_of_int index))
      | Def id | Con id -> add (short_name (global st id).name)
      | Meta id -> (
          match meta_name id with
          | Some name -> add name
          | None -> add ("_" ^ string_of_int id))
      | Lit (Nat number) -> add (string_of_int number)
      | Lit (Wide_nat number) -> add (Wide.to_string number)
      | Lit (Float x) -> add (float_text x)
      | Lit (Text (bytes, start)) ->
          add (Printf.sprintf "%S" (text_contents bytes start))
      | Lit (Character code) -> add (Printf.sprintf "'\\x%x'" code)
      | Lit (Word { high; low }) -> add ("word64[" ^ word_text ~high ~low ^ "]")
      | Lit (Name (Defined_name id | Refixed_name (id, _))) ->
          add ("quote " ^ short_name (global st id).name)
      | Lit (Name (Copied_name { spelling; _ })) ->
          add ("quote " ^ short_name spelling)
      | Lit (Metavariable id) -> add ("_" ^ string_of_int id)
      | Sort (Universe level) -> sort names precedence "Set" level
      | Sort (Proposition level) -> sort names precedence "Prop" level
      | Sort (Omega level) ->
          add "Setω";
          if level > 0 then add (subscript level)
      | Sort (Strict level) -> sort names precedence "SSet" level
      | Sort (Strict_omega level) ->
          add "SSetω";
          if level > 0 then add (subscript level)
      | Sort (Proposition_omega level) ->
          add "Propω";
          if level > 0 then add (subscript level)
      | Sort Interval_universe -> add "IUniv"
      | Sort Level_universe -> add "LevelUniv"
      | Sort Size_universe -> add "SizeUniv"
      | Lam (binder, body) ->
          let name = fresh names binder.name in
          parenthesize precedence Binder (fun () ->
              add "λ ";
              if binder.visibility = Implicit then add "{";
              add name;
              if binder.visibility = Implicit then add "}";
              add " → ";
              go (name :: names) Binder body)
      | Pi (binder, domain, codomain) ->
          parenthesize precedence Binder (fun () ->
              if binder.irrelevant then add ".";
              if binder.erased then add "@0 ";
              if binder.visibility = Explicit && not (free_in 0 codomain) then (
                go names Operator domain;
                add " → ";
                go ("_" :: names) Binder codomain)
              else
                let name = fresh names binder.name in
                let opening, closing =
                  match binder.visibility with
                  | Explicit -> ("(", ")")
                  | Implicit -> ("{", "}")
                  | Instance -> ("⦃ ", " ⦄")
                in
                add opening;
                add name;
                add " : ";
                go names Binder domain;
                add closing;
                add " → ";
                go (name :: names) Binder codomain)
      | Proj (record, _, projection) ->
          let field = short_name (global st projection).name in
          parenthesize precedence Application (fun () ->
              match projections with
              | Postfix when not (String.contains field '_') ->
                  go names Application record;
                  add " .";
                  add field
              | Prefix | Postfix ->
                  add field;
                  add " ";
                  go names Atom record)
      | App (Def id, _) when id = erased -> add (short_name (global st id).name)
      | App _ when path_application st term ->
          (* A path application is written as an application. *)
          let _, arguments = spine_view [] term in
          go names precedence
            (match List.filteri (fun index _ -> index >= 4) arguments with
            | path :: rest -> List.fold_left (fun fn x -> App (fn, x)) path rest
            | [] -> term)
      | App _ when Option.is_some (named_meta term) ->
          add (Option.get (named_meta term))
      | App _ -> (
          let head, arguments = spine_view [] term in
          let name =
            match head with
            | Def id | Con id -> Some (short_name (global st id).name)
            | _ -> None
          in
          match name with
          | Some name
            when String.contains name '_' && name <> "_"
                 && operator names precedence name arguments ->
              ()
          | _ ->
              parenthesize precedence Application (fun () ->
                  go names Application head;
                  List.iter
                    (fun argument ->
                      add " ";
                      go names Atom argument)
                    arguments))
  and sort names precedence name level =
    match closed_level level with
    | Some 0 -> add name
    | Some level -> add (name ^ subscript level)
    | None ->
        parenthesize precedence Application (fun () ->
            add name;
            add " ";
            go names Atom level)
  and operator names precedence name arguments =
    (* Fill the trailing holes; implicit leading arguments are not shown. *)
    let parts = String.split_on_char '_' name in
    let holes = List.length parts - 1 in
    let count = List.length arguments in
    if count < holes then false
    else
      let rec drop count list =
        if count = 0 then list else drop (count - 1) (List.tl list)
      in
      let arguments = ref (drop (count - holes) arguments) in
      parenthesize precedence Operator (fun () ->
          let first = ref true in
          List.iteri
            (fun index part ->
              if part <> "" then (
                if not !first then add " ";
                add part;
                first := false);
              if index < holes then (
                if not !first then add " ";
                go names Application (List.hd !arguments);
                arguments := List.tl !arguments;
                first := false))
            parts);
      true
  and parenthesize precedence level body =
    if precedence > level then (
      add "(";
      body ();
      add ")")
    else body ()
  in
  go names Binder term;
  Buffer.contents buffer
