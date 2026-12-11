open Core
open Context
open Session
open Patterns

(* A function whose result is a record can be defined by giving each field of
   the result: [fst (pair n) = …] and [snd (pair n) = …] define [pair]. Each
   field becomes a function of its own over the arguments of [pair], and
   [pair] is the record's constructor applied to those functions. For a record
   with eta-equality that is the function the clauses describe, because every
   value of the record is its constructor applied to its projections.

   A value of a coinductive record cannot be unfolded like that: it may be
   infinite. Such a definition, as one of any record without eta, is a
   [Copattern] leaf that stays stuck until it is projected, and the
   projection runs the function of that field. *)

type part = {
  auxiliary : int;
  name : string;
  token : int;
  irrelevant : bool;
  first : int;
  last : int;
  clauses : (int * Parse.clause * lhs) list;
}

let projected (_, _, lhs) = match lhs with Lhs_field _ -> true | _ -> false

let hidden_pattern (tree : Parse.expr Mixfix.tree) =
  match tree with
  | Mixfix.Leaf { form = Parse.Braces _ | Parse.Double_braces _; _ } -> true
  | _ -> false

(* Take the innermost projection off a clause head: [π (f p̄) q̄] becomes the
   head [g p̄ q̄] of a clause of the function [g] that defines the field [π]
   of [f]. Projections around it stay in place and are taken off when [g] is
   defined in its turn. *)
let rec peel = function
  | Lhs_field (Lhs_name (_, head, before), field, token, after) ->
      Some
        ( field,
          token,
          before,
          after,
          fun name -> Lhs_name (name, head, before @ after) )
  | Lhs_field (inner, field, token, after) ->
      Option.map
        (fun (first, first_token, before, innermost, rebuild) ->
          ( first,
            first_token,
            before,
            innermost,
            fun name -> Lhs_field (rebuild name, field, token, after) ))
        (peel inner)
  | Lhs_name _ | Lhs_ellipsis -> None

let rec open_result e (ctx : ctx) type_ =
  match Core.force e.core type_ with
  | VPi (binder, domain, closure) ->
      let variable = VRigid (ctx.level, []) in
      open_result e
        (bind e ctx "" binder domain)
        (Core.instantiate e.core closure variable)
  | result -> (ctx, result)

(* Split the clauses of [id] by the field they define, declare a function for
   each field, and make [id] the constructor applied to those functions. The
   parts come back in the order their fields are first given. *)
let plan e (ctx : ctx) id name head (clauses : (int * Parse.clause * lhs) list)
    =
  let target = ref (Core.global e.core id).type_value in
  for slot = 0 to ctx.level - 1 do
    target := instantiate_pi e !target (slot_value ctx slot)
  done;
  let inner, result = open_result e ctx !target in
  let not_a_record () =
    fail e head
      (Printf.sprintf
         "%s cannot be defined by projections: its result type %s is not a \
          record type"
         name (show e inner result))
  in
  let data, info, spine =
    match result with
    | VDef (data, spine) -> (
        match datatype_of e data with
        | Some info when info.record && info.defined -> (data, info, spine)
        | _ -> not_a_record ())
    | _ -> not_a_record ()
  in
  let lazy_ = (not info.eta) || Ids.mem e.session.coinductive data in
  (* A record that clauses can match on without eta could then tell a
     value by copatterns from its constructor. *)
  if lazy_ && not (Ids.mem e.session.unmatchable data) then
    fail e head
      (Printf.sprintf "Copattern matching is disabled for record %s"
         (Core.short_name (Core.global e.core data).name));
  let arity = inner.level - ctx.level in
  let explicit =
    List.length
      (List.filter
         (fun (binder : binder) -> binder.visibility = Explicit)
         (take arity inner.binders))
  in
  let ends_hidden =
    match inner.binders with
    | binder :: _ when arity > 0 -> binder.visibility <> Explicit
    | _ -> false
  in
  let count = Array.length info.projections in
  let field_name index =
    Core.short_name (Core.global e.core info.projections.(index)).name
  in
  let auxiliary_name index = name ^ "-" ^ field_name index in
  let groups = Array.make count [] in
  let first = Array.make count (-1) in
  let last = Array.make count (-1) in
  let tokens = Array.make count head in
  let current = ref (-1) in
  List.iteri
    (fun position ((token, clause, lhs) as entry) ->
      match lhs with
      | Lhs_ellipsis ->
          if !current < 0 then
            fail e token "an ellipsis needs a preceding with clause";
          groups.(!current) <- entry :: groups.(!current);
          last.(!current) <- position
      | _ -> (
          match peel lhs with
          | None ->
              unsupported e token
                (Printf.sprintf
                   "clauses of %s both with and without a projection" name)
          | Some (candidates, field_token, before, after, rebuild) ->
              (* An overloaded projection stands for the field of the record
                 being defined, as in Agda's [disambiguateProjection]. *)
              let index =
                match
                  List.find_map
                    (fun field ->
                      match Ids.find_opt e.session.fields field with
                      | Some (record, index) when record = data -> Some index
                      | _ -> None)
                    candidates
                with
                | Some index -> index
                | None ->
                    fail e field_token
                      (Printf.sprintf "%s is not a field of the record type %s"
                         (Core.short_name
                            (Core.global e.core (List.hd candidates)).name)
                         (show e inner result))
              in
              let given =
                List.length
                  (List.filter
                     (fun pattern -> not (hidden_pattern pattern))
                     before)
              in
              if given <> explicit then
                fail e field_token
                  (Printf.sprintf
                     "the projection %s applies to %s after its %d explicit \
                      arguments, but %d are matched here"
                     (field_name index) name explicit given);
              (match after with
              | pattern :: _ when hidden_pattern pattern && ends_hidden ->
                  unsupported e field_token
                    "a hidden pattern after the projection of a function whose \
                     last argument is hidden"
              | _ -> ());
              if first.(index) < 0 then (
                first.(index) <- position;
                tokens.(index) <- field_token);
              last.(index) <- position;
              current := index;
              groups.(index) <-
                (token, clause, rebuild (auxiliary_name index))
                :: groups.(index)))
    clauses;
  (* Agda lets a definition by copatterns omit the clauses of an instance
     field; instance search supplies the field. *)
  let instance_fields = Array.make count false in
  (let rec fields index type_ =
     match Core.force e.core type_ with
     | VPi (binder, _, closure) when index < count ->
         instance_fields.(index) <- binder.visibility = Instance;
         fields (index + 1)
           (Core.instantiate e.core closure (VRigid (index, [])))
     | _ -> ()
   in
   fields 0
     (List.fold_left (instantiate_pi e)
        (Core.global e.core info.constructors.(0)).type_value
        (take info.parameters (arguments_of_spine spine))));
  Array.iteri
    (fun index group ->
      if group = [] && not instance_fields.(index) then
        fail e head
          (Printf.sprintf
             "incomplete pattern matching: no clause defines the field %s of %s"
             (field_name index) name))
    groups;
  (* The type of a field's function: the field's type at [id] applied to its
     arguments. Earlier fields appear in it as projections of that value. *)
  let parameters = take info.parameters (arguments_of_spine spine) in
  let self =
    let rec go value slot =
      if slot = inner.level then value
      else go (Core.apply e.core value (slot_value inner slot)) (slot + 1)
    in
    go (Core.eval e.core [] (Def id)) 0
  in
  let auxiliaries =
    Array.mapi
      (fun index projection ->
        let type_ =
          List.fold_left (instantiate_pi e)
            (Core.global e.core projection).type_value (parameters @ [ self ])
        in
        let auxiliary =
          add_function e ctx (auxiliary_name index)
            (close_above ctx.level inner (quote e inner type_))
        in
        if Ids.mem e.session.irrelevant projection then
          Ids.replace e.session.irrelevant auxiliary ();
        (if groups.(index) = [] then
           let evidence =
             Instances.resolve e inner head
               ~irrelevant:(irrelevant_field info index)
               type_
           in
           let rec bound count tree =
             if count = 0 then tree else bound (count - 1) (Bind tree)
           in
           install e auxiliary (bound inner.level (Body evidence)));
        auxiliary)
      info.projections
  in
  let over term =
    let rec go term slot =
      if slot = inner.level then term
      else go (App (term, Var (inner.level - 1 - slot))) (slot + 1)
    in
    go term 0
  in
  (* An irrelevant field holds the one erased value, whatever its clauses
     say; they are checked all the same. *)
  let leaf =
    if lazy_ then
      Copattern
        {
          record = data;
          fields =
            Iarray.init count (fun index ->
                if irrelevant_field info index then Core.erased
                else auxiliaries.(index));
        }
    else
      let body = ref (Con info.constructors.(0)) in
      Array.iteri
        (fun index auxiliary ->
          body :=
            App
              ( !body,
                if irrelevant_field info index then Def Core.erased
                else over (Def auxiliary) ))
        auxiliaries;
      Body !body
  in
  let rec bound count tree =
    if count = 0 then tree else bound (count - 1) (Bind tree)
  in
  install e id (bound inner.level leaf);
  List.filter (fun part -> part.clauses <> [])
  @@ List.sort
       (fun left right -> Int.compare left.first right.first)
       (List.init count (fun index ->
            {
              auxiliary = auxiliaries.(index);
              name = auxiliary_name index;
              token = tokens.(index);
              irrelevant = Ids.mem e.session.irrelevant auxiliaries.(index);
              first = first.(index);
              last = last.(index);
              clauses = List.rev groups.(index);
            }))

(* Hide the fields whose clauses are not all given before [part] begins, run
   [check], and show them again. Upstream checks clause by clause, so a clause
   sees every clause before it; a field hidden here is one of which upstream
   has seen only some clauses, and what is hidden cannot reduce. *)
let define e (parts : part list) check =
  let defined = ref [] in
  List.iter
    (fun part ->
      let hidden =
        List.filter_map
          (fun (earlier : part) ->
            if earlier.last < part.first then None
            else
              match (Core.global e.core earlier.auxiliary).definition with
              | Function fn ->
                  let tree = fn.tree in
                  fn.tree <- None;
                  Some (fn, tree)
              | _ -> None)
          !defined
      in
      if part.irrelevant then e.erasing <- e.erasing + 1;
      Fun.protect
        ~finally:(fun () ->
          if part.irrelevant then e.erasing <- e.erasing - 1;
          List.iter (fun ((fn : function_), tree) -> fn.tree <- tree) hidden)
        (fun () -> check part);
      defined := part :: !defined)
    parts
