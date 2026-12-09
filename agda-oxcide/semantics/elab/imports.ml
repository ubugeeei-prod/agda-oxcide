open Session

let retag level scope =
  Scope.map scope (function
    | Global (id, prefix) -> Global (id, min prefix level)
    | other -> other)

let merge_scope e ~public (contents : entity Scope.t) =
  Scope.fold_names contents () (fun name (entry : entity Scope.entry) () ->
      let merged =
        match (entry.entity, Scope.find e.scope name) with
        | Constructors added, Some { entity = Constructors existing; _ } ->
            {
              Scope.entity =
                Constructors
                  (added
                  @ List.filter (fun id -> not (List.mem id added)) existing);
              fixity =
                (match Scope.find e.scope name with
                | Some existing ->
                    Scope.merge_fixity entry.fixity existing.fixity
                | None -> entry.fixity);
            }
        | _ -> entry
      in
      e.scope <- Scope.add e.scope name merged;
      if public then e.exports <- Scope.add e.exports name entry);
  Scope.fold_modules contents () (fun name inner () ->
      e.scope <- Scope.add_module e.scope [ name ] inner;
      if public then e.exports <- Scope.add_module e.exports [ name ] inner)

let apply_directive e token (contents : entity Scope.t)
    (directive : Parse.directive) =
  let find (item : Parse.item) =
    let name = text e item.name in
    if item.module_ then (
      if Scope.find_module contents [ name ] = None then
        fail e item.name ("the module does not export the module " ^ name))
    else if Scope.find contents name = None then
      fail e item.name ("the module does not export " ^ name);
    name
  in
  let add result (item : Parse.item) target =
    let name = find item in
    if item.module_ then
      Scope.add_module result [ target ]
        (Option.get (Scope.find_module contents [ name ]))
    else Scope.add result target (Option.get (Scope.find contents name))
  in
  let renamed =
    List.map
      (fun (rename : Parse.rename) -> (find rename.from, rename))
      directive.renaming
  in
  let hidden = List.map find directive.hiding in
  ignore token;
  let base =
    match directive.using with
    | Some items ->
        List.fold_left
          (fun result (item : Parse.item) -> add result item (text e item.name))
          (Scope.empty ()) items
    | None ->
        let result =
          Scope.fold_names contents (Scope.empty ()) (fun name entry result ->
              if List.mem name hidden || List.mem_assoc name renamed then result
              else Scope.add result name entry)
        in
        Scope.fold_modules contents result (fun name inner result ->
            if List.mem name hidden then result
            else Scope.add_module result [ name ] inner)
  in
  List.fold_left
    (fun result (_, (rename : Parse.rename)) ->
      add result rename.from (text e rename.to_))
    base renamed
