open Core
open Context
open Session
open Operators
open Metas
open Datatypes

let rec mentions_global id = function
  | Def other | Con other -> other = id
  | Var _ | Meta _ | Lit _ -> false
  | Lam (_, body) -> mentions_global id body
  | Pi (_, domain, body) -> mentions_global id domain || mentions_global id body
  | App (fn, argument) -> mentions_global id fn || mentions_global id argument
  | Proj (record, _, _) -> mentions_global id record
  | Sort (Universe level | Proposition level) -> mentions_global id level
  | Sort (Omega _) -> false

(* [body] elaborates the declarations that follow the fields: the body of the
   record's module, in a context and with the fields put in scope by
   [prepare], and answers what that body exports. *)
let record ~body:elaborate e ctx token name params signature body =
  let id, inner =
    match (signature, existing_datatype e name) with
    | Some signature, None ->
        let id =
          data_header e ctx token name params signature ~is_record:true
        in
        (id, reopen_parameters e ctx id params token)
    | Some _, Some id when List.mem id e.headers ->
        e.headers <- List.filter (fun other -> other <> id) e.headers;
        (id, reopen_parameters e ctx id params token)
    | Some _, Some _ -> fail e name ("duplicate definition of " ^ text e name)
    | None, Some id -> (id, reopen_parameters e ctx id params token)
    | None, None ->
        fail e name ("the record " ^ text e name ^ " has no signature")
  in
  match body with
  | None ->
      (* A signature alone: the fields must follow in this block. *)
      if not (is_pending e id) then e.pending <- (id, name) :: e.pending
  | Some body ->
      e.pending <- List.filter (fun (other, _) -> other <> id) e.pending;
      let info = Option.get (datatype_of e id) in
      let sort = data_sort e inner id in
      let constructor_name = ref None in
      let eta = ref None in
      let fields = ref [] in
      let fielded = ref inner in
      let total = ref sort in
      let sorts = ref [] in
      let rest = ref [] in
      List.iter
        (fun (declaration : Parse.declaration) ->
          match declaration.decl with
          | Parse.Record_constructor constructor ->
              constructor_name := Some constructor
          | Parse.Record_directive directive -> (
              match text e directive with
              | "eta-equality" -> eta := Some true
              | "no-eta-equality" -> eta := Some false
              | "inductive" -> ()
              | "coinductive" -> unsupported e directive "coinductive records"
              | other -> unsupported e directive ("record directive " ^ other))
          | Parse.Block (Parse.Field, signatures) ->
              (match !rest with
              | (other : Parse.declaration) :: _ ->
                  unsupported e other.token
                    "a declaration between the fields of a record"
              | [] -> ());
              List.iter
                (fun (field : Parse.declaration) ->
                  match field.decl with
                  | Parse.Signature { names; type_; irrelevant; visibility } ->
                      List.iter
                        (fun field_name ->
                          let mark = Core.meta_count e.core in
                          (* A generalizable variable in a field's type is a
                             hidden argument of that field. *)
                          let term, field_sort =
                            match
                              Generalization.signature ~sorts:true e !fielded
                                type_
                            with
                            | term, sort, 0 -> (term, sort)
                            | term, _, _ -> (
                                try (term, Kernel.core_sort e !fielded term)
                                with Kernel.Ill_typed reason ->
                                  fail e field_name
                                    ("the type of this field is not \
                                      well-formed after generalization: "
                                   ^ reason))
                          in
                          finish_declaration e mark;
                          let spelling = text e field_name in
                          let binder =
                            {
                              name = spelling;
                              visibility = visibility_of visibility;
                              irrelevant;
                            }
                          in
                          fields := (spelling, binder, term) :: !fields;
                          sorts := (field_sort, !fielded.level) :: !sorts;
                          fielded :=
                            bind e !fielded spelling binder
                              (eval e !fielded term))
                        names
                  | _ -> fail e field.token "expected a field signature")
                signatures
          | Parse.Fixity _ | Parse.Pragma -> ()
          | _ -> rest := declaration :: !rest)
        (flatten_instances body);
      let fields = List.rev !fields in
      List.iter
        (fun (field_sort, level) ->
          (* A field's sort may not depend on earlier fields. *)
          let term = Core.quote e.core level (VSort field_sort) in
          for index = 0 to level - inner.level - 1 do
            if Core.free_in index term then
              fail e token "a field's universe cannot depend on earlier fields"
          done;
          let rec dummies count env =
            if count = 0 then env
            else dummies (count - 1) (Core.zero_level :: env)
          in
          let strengthened =
            match
              Core.eval e.core (dummies (level - inner.level) inner.env) term
            with
            | VSort strengthened -> strengthened
            | _ -> raise (Internal "field sort")
          in
          if not (Core.sort_leq e.core inner.level strengthened !total) then
            fail e token "a field does not fit in the universe of its record")
        !sorts;
      (* Constructor: fields → R params. *)
      let count = List.length fields in
      let target =
        let rec apply term slot =
          if slot = inner.level then term
          else
            apply (App (term, Var (inner.level + count - 1 - slot))) (slot + 1)
        in
        apply (Def id) 0
      in
      let constructor_type =
        List.fold_right
          (fun (_, binder, term) body -> Pi (binder, term, body))
          fields target
      in
      let closed = close_hidden inner constructor_type in
      let display =
        match !constructor_name with
        | Some constructor -> text e constructor
        | None -> text e name ^ ".constructor"
      in
      let constructor =
        Core.add_global e.core ~name:(qualified e display) ~type_:closed
          ~type_value:(Core.eval e.core [] closed)
          (Constructor
             {
               datatype = id;
               ordinal = 0;
               parameters = inner.level;
               fields = count;
             })
      in
      if e.root then e.session.definitions <- e.session.definitions + 1;
      info.constructors <- [| constructor |];
      (* Projections. *)
      let record_type =
        let rec apply value slot =
          if slot = inner.level then value
          else apply (Core.apply e.core value (slot_value inner slot)) (slot + 1)
        in
        apply (Core.eval e.core [] (Def id)) 0
      in
      let with_record = bind e inner "" (Core.explicit "r") record_type in
      let record_value = VRigid (inner.level, []) in
      let projections = Array.make count 0 in
      let values = ref [] in
      let space = ref (Scope.empty ()) in
      List.iteri
        (fun index (spelling, (binder : binder), term) ->
          let field_type = Core.eval e.core (!values @ inner.env) term in
          let field_term = quote e with_record field_type in
          let closed =
            close_hidden inner
              (Pi (Core.explicit "r", quote e inner record_type, field_term))
          in
          let projection =
            Core.add_global e.core
              ~name:(qualified e (text e name ^ "." ^ spelling))
              ~type_:closed
              ~type_value:(Core.eval e.core [] closed)
              (Function { tree = None; constant = None; builtin = None })
          in
          if e.root then e.session.definitions <- e.session.definitions + 1;
          projections.(index) <- projection;
          Hashtbl.replace e.session.fields projection (id, index);
          if binder.irrelevant then
            Hashtbl.replace e.session.irrelevant projection ();
          let rec wrap count tree =
            if count = 0 then tree else wrap (count - 1) (Bind tree)
          in
          install e projection
            (wrap (inner.level + 1) (Body (Proj (Var 0, index, projection))));
          values := Core.project e.core record_value index projection :: !values;
          space :=
            Scope.add !space spelling
              {
                Scope.entity =
                  Global (projection, ctx.level, inner.level + 1 - ctx.level);
                fixity = pending_fixity e spelling;
              })
        fields;
      info.projections <- projections;
      info.irrelevant <-
        Array.of_list
          (List.map (fun (_, (binder : binder), _) -> binder.irrelevant) fields);
      Positivity.check e [| token |] id;
      let recursive =
        List.exists (fun (_, _, term) -> mentions_global id term) fields
      in
      info.eta <- (match !eta with Some eta -> eta | None -> not recursive);
      info.defined <- true;
      (* What follows the fields is the rest of the record's module. It is
         elaborated over the parameters, hidden as they are for a projection,
         and one value of the record; a field there is the projection of that
         value. *)
      (match List.rev !rest with
      | [] -> ()
      | declarations ->
          let hidden =
            {
              inner with
              binders =
                List.map
                  (fun (binder : binder) ->
                    { binder with visibility = Implicit })
                  inner.binders;
            }
          in
          let over = bind e hidden "" (Core.explicit "r") record_type in
          let prepare () =
            List.iteri
              (fun index (spelling, _, _) ->
                e.scope <-
                  Scope.add e.scope spelling
                    {
                      Scope.entity = Global (projections.(index), over.level, 0);
                      fixity = pending_fixity e spelling;
                    })
              fields
          in
          let contents = elaborate over ~prepare (text e name) declarations in
          Scope.fold_names contents () (fun spelling entry () ->
              space := Scope.add !space spelling entry);
          Scope.fold_modules contents () (fun spelling inner () ->
              space := Scope.add_module !space [ spelling ] inner));
      (* The constructor's name is in scope after the record, not inside it. *)
      (match !constructor_name with
      | Some named -> declare e (text e named) (Constructors [ constructor ])
      | None -> ());
      e.scope <- Scope.add_module e.scope [ text e name ] !space;
      if not e.private_ then
        e.exports <- Scope.add_module e.exports [ text e name ] !space
