open Session

(* The names of a module as they are seen from a context of [level] slots:
   what a definition took from the slots beyond it is now asked of whoever
   uses it, as parameters of the module. *)
let retag level scope =
  let rec entity = function
    | Global ({ prefix; parameters; _ } as entry) when prefix > level ->
        Global
          {
            entry with
            prefix = level;
            parameters = parameters + (prefix - level);
          }
    | Notation notation ->
        Notation { notation with target = entity notation.target }
    | other -> other
  in
  Scope.map scope entity

(* Constructors and pattern synonyms of one name can be combined. A
   definition is the same binding however the name was reached. *)
let same_binding (left : entity Scope.entry) (right : entity Scope.entry) =
  match (left.entity, right.entity) with
  | Global { id = left_id; _ }, Global { id = right_id; _ }
    when left_id = right_id ->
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
  | Synonym existing, Synonym added ->
      Some
        {
          Scope.entity = Synonym (merge_synonyms existing added);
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

(* A qualified path can also contain a local module or another file.
   Replace it only while it points to this import's selected view. *)
let points_to e path view =
  List.iter (fun _ -> Core.tick e.core) path;
  match Scope.find_module e.scope path with
  | Some bound -> bound == view
  | None -> false

let remember_file_alias e file path view =
  if e.file_scope && e.nesting = 0 && points_to e path view then
    let earlier =
      Option.value (Names.find_opt file e.file_aliases) ~default:[]
    in
    e.file_aliases <- Names.add file ((path, view) :: earlier) e.file_aliases

(* Opening a file reinstalls its exported scope at earlier aliases. The
   directive on the opening controls only which names become unqualified. *)
let reopen_file_aliases e file exported =
  if e.file_scope && e.nesting = 0 then
    match Names.find_opt file e.file_aliases with
    | None -> ()
    | Some earlier ->
        List.iter
          (fun (path, view) ->
            if points_to e path view then
              e.scope <- Scope.add_module e.scope path exported)
          earlier;
        e.file_aliases <- Names.remove file e.file_aliases

(* Names re-exported from a module that was opened without its parameters
   keep those parameters, which are not parameters of the module that
   re-exports them. *)
let foreign scope =
  let rec entity = function
    | Global ({ parameters; _ } as entry) when parameters > 0 ->
        Global { entry with parameters = 0; reexported = true }
    | Notation notation ->
        Notation { notation with target = entity notation.target }
    | other -> other
  in
  Scope.map scope entity

(* Whether two entries of one name are the same thing, or may stand side by
   side: a definition reached a second way is itself, constructors share a
   name with constructors, and fields with fields. *)
let compatible e (left : entity) (right : entity) =
  let field = function
    | Global { id; _ } -> Hashtbl.mem e.session.field_names id
    | _ -> false
  in
  match (left, right) with
  | Global { id = left_id; _ }, Global { id = right_id; _ } ->
      left_id = right_id || (field left && field right)
  | Constructors _, Constructors _
  | Synonym _, Synonym _
  | Notation _, Notation _ ->
      true
  | left, right -> left = right

(* Opening joins constructors and pattern synonyms with existing overloads.
   For other compatible entries the later binding is taken. Incompatible
   entries produce an ambiguous name, reported when the name is used. *)
let overlay e (existing : entity Scope.entry) (added : entity Scope.entry) =
  let candidates = function Ambiguous list -> list | entity -> [ entity ] in
  match (existing.entity, added.entity) with
  | Constructors before, Constructors after ->
      {
        Scope.entity =
          Constructors
            (after @ List.filter (fun id -> not (List.mem id after)) before);
        fixity = Scope.merge_fixity added.fixity existing.fixity;
      }
  | Synonym before, Synonym after ->
      {
        Scope.entity = Synonym (merge_synonyms after before);
        fixity = Scope.merge_fixity added.fixity existing.fixity;
      }
  | before, after when compatible e before after -> added
  | Ambiguous list, after when List.exists (compatible e after) list -> existing
  | before, after ->
      {
        Scope.entity = Ambiguous (candidates before @ candidates after);
        fixity = Scope.merge_fixity added.fixity existing.fixity;
      }

(* Bring the names of an opened module into scope. What is opened [public]
   becomes the module's own, so there a name that the module already exports
   as something else is declared twice. *)
let merge_scope e token ~public (contents : entity Scope.t) =
  let add scope name (entry : entity Scope.entry) =
    Scope.add scope name
      (match Scope.find scope name with
      | Some existing -> overlay e existing entry
      | None -> entry)
  in
  Scope.fold_names contents () (fun name (entry : entity Scope.entry) () ->
      (if public then
         match Scope.find e.exports name with
         | Some existing when not (compatible e existing.entity entry.entity) ->
             fail e token
               ("duplicate definition of " ^ name
              ^ ": the module already exports that name")
         | _ -> ());
      e.scope <- add e.scope name entry;
      if public then e.exports <- add e.exports name entry);
  Scope.fold_modules contents () (fun name inner () ->
      bind_module e ~public name inner)

let select e (contents : entity Scope.t) (directive : Parse.directive) =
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
  let add result (item : Parse.item) target fixity =
    let name = find item in
    if item.module_ then
      Scope.add_module result [ target ]
        (Option.get (Scope.find_module contents [ name ]))
    else
      let entry = Option.get (Scope.find contents name) in
      let entry =
        match fixity with
        | None -> entry
        | Some (fixity : Parse.rename_fixity) ->
            {
              entry with
              fixity = mixfix_fixity fixity.associativity fixity.level;
            }
      in
      (match entry.entity with
      | Global { id; _ } when not (String.equal name target) ->
          note_literal_name e id target
      | _ -> ());
      let result = Scope.add result target entry in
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
               add result item (text e item.name) None)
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
      add result rename.from (text e rename.to_) rename.fixity)
    base renamed

let apply_directive e _token contents (directive : Parse.directive) =
  match (directive.using, directive.hiding, directive.renaming) with
  | None, [], [] -> contents
  | _ -> select e contents directive
