open Session

(* The names of a module as they are seen from a context of [level] slots:
   what a definition took from the slots beyond it is now asked of whoever
   uses it, as parameters of the module. *)
let retag level scope =
  let rec entity = function
    | Global (id, prefix, parameters) when prefix > level ->
        let cut = prefix - level in
        Global
          ( id,
            level,
            if parameters < 0 then parameters - cut else parameters + cut )
    | Notation notation ->
        Notation { notation with target = entity notation.target }
    | other -> other
  in
  Scope.map scope entity

(* Whether two bindings of one name are one binding. Constructors of one name
   are, whatever datatypes they build; a definition is itself however it was
   reached. *)
let same_binding (left : entity Scope.entry) (right : entity Scope.entry) =
  match (left.entity, right.entity) with
  | Global (left_id, _, _), Global (right_id, _, _) when left_id = right_id ->
      Some left
  | Constructors existing, Constructors added ->
      Some
        {
          Scope.entity =
            Constructors
              (existing
              @ List.filter (fun id -> not (List.mem id existing)) added);
          fixity = Scope.merge_fixity left.fixity right.fixity;
        }
  | left_entity, right_entity when left_entity = right_entity -> Some left
  | _ -> None

(* Modules of one name stand side by side: [Reflects.recompute] is looked up
   in the module a file was imported as and in the module of the datatype
   that the file declares under the same name. *)
let bind_module e ~public name contents =
  e.scope <- Scope.join_module ~merge:same_binding e.scope name contents;
  if public then
    e.exports <- Scope.join_module ~merge:same_binding e.exports name contents

(* Names re-exported from a module that was opened without its parameters
   keep those parameters, which are not parameters of the module that
   re-exports them. *)
let foreign scope =
  let rec entity = function
    | Global (id, prefix, parameters) when parameters > 0 ->
        Global (id, prefix, -parameters)
    | Notation notation ->
        Notation { notation with target = entity notation.target }
    | other -> other
  in
  Scope.map scope entity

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
      bind_module e ~public name inner)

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
  (* A name that is used or renamed takes the module of the same name with
     it, if there is one; [module x] is the module alone. *)
  let add result (item : Parse.item) target =
    let name = find item in
    if item.module_ then
      Scope.add_module result [ target ]
        (Option.get (Scope.find_module contents [ name ]))
    else
      let result =
        Scope.add result target (Option.get (Scope.find contents name))
      in
      match Scope.find_module contents [ name ] with
      | Some inner -> Scope.add_module result [ target ] inner
      | None -> result
  in
  let renamed =
    List.map
      (fun (rename : Parse.rename) -> (find rename.from, rename))
      directive.renaming
  in
  (* [hiding (x)] hides the name [x] and the module [x]; [hiding (module x)]
     hides the module only. *)
  let hidden =
    List.filter_map
      (fun (item : Parse.item) ->
        if item.module_ then None else Some (find item))
      directive.hiding
  in
  let hidden_modules =
    List.map (fun (item : Parse.item) -> text e item.name) directive.hiding
  in
  List.iter
    (fun (item : Parse.item) -> if item.module_ then ignore (find item))
    directive.hiding;
  ignore token;
  (* A notation comes and goes with the name it was declared for. *)
  let notations_of keep result =
    Scope.fold_names contents result (fun name entry result ->
        match entry.entity with
        | Notation notation when keep notation.target_name ->
            Scope.add result name entry
        | _ -> result)
  in
  let base =
    match directive.using with
    | Some items ->
        let chosen =
          List.filter_map
            (fun (item : Parse.item) ->
              if item.module_ then None else Some (text e item.name))
            items
          @ List.map fst renamed
        in
        notations_of
          (fun target -> List.mem target chosen)
          (List.fold_left
             (fun result (item : Parse.item) ->
               add result item (text e item.name))
             (Scope.empty ()) items)
    | None ->
        let result =
          Scope.fold_names contents (Scope.empty ()) (fun name entry result ->
              let dropped =
                match entry.entity with
                | Notation notation -> List.mem notation.target_name hidden
                | _ -> List.mem name hidden || List.mem_assoc name renamed
              in
              if dropped then result else Scope.add result name entry)
        in
        Scope.fold_modules contents result (fun name inner result ->
            if List.mem name hidden_modules || List.mem_assoc name renamed then
              result
            else Scope.add_module result [ name ] inner)
  in
  List.fold_left
    (fun result (_, (rename : Parse.rename)) ->
      add result rename.from (text e rename.to_))
    base renamed
