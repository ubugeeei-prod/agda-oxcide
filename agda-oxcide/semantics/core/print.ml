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

let print st names term =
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
  (* precedence: 0 binder body, 1 operator argument, 2 application argument *)
  let rec go names precedence term =
    if Buffer.length buffer > 65536 then add "…"
    else
      match term with
      | Var index -> (
          match List.nth_opt names index with
          | Some name -> add name
          | None -> add ("@" ^ string_of_int index))
      | Def id | Con id -> add (short_name (global st id).name)
      | Meta id -> add ("_" ^ string_of_int id)
      | Lit (Nat number) -> add (string_of_int number)
      | Lit (Text (bytes, start)) ->
          add (Printf.sprintf "%S" (text_contents bytes start))
      | Lit (Character code) -> add (Printf.sprintf "'\\x%x'" code)
      | Sort (Universe level) -> sort names precedence "Set" level
      | Sort (Proposition level) -> sort names precedence "Prop" level
      | Sort (Omega level) ->
          add "Setω";
          if level > 0 then add (subscript level)
      | Lam (binder, body) ->
          let name = fresh names binder.name in
          parenthesize precedence 0 (fun () ->
              add "λ ";
              if binder.visibility = Implicit then add "{";
              add name;
              if binder.visibility = Implicit then add "}";
              add " → ";
              go (name :: names) 0 body)
      | Pi (binder, domain, codomain) ->
          parenthesize precedence 0 (fun () ->
              if binder.irrelevant then add ".";
              if binder.visibility = Explicit && not (free_in 0 codomain) then (
                go names 1 domain;
                add " → ";
                go ("_" :: names) 0 codomain)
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
                go names 0 domain;
                add closing;
                add " → ";
                go (name :: names) 0 codomain)
      | Proj (record, _, projection) ->
          parenthesize precedence 2 (fun () ->
              add (short_name (global st projection).name);
              add " ";
              go names 2 record)
      | App (Def id, _) when id = erased -> add (short_name (global st id).name)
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
              parenthesize precedence 2 (fun () ->
                  go names 2 head;
                  List.iter
                    (fun argument ->
                      add " ";
                      go names 3 argument)
                    arguments))
  and sort names precedence name level =
    match closed_level level with
    | Some 0 -> add name
    | Some level -> add (name ^ subscript level)
    | None ->
        parenthesize precedence 2 (fun () ->
            add name;
            add " ";
            go names 3 level)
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
      parenthesize precedence 1 (fun () ->
          let first = ref true in
          List.iteri
            (fun index part ->
              if part <> "" then (
                if not !first then add " ";
                add part;
                first := false);
              if index < holes then (
                if not !first then add " ";
                go names 2 (List.hd !arguments);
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
  go names 0 term;
  Buffer.contents buffer
