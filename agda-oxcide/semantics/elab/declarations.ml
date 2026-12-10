open Core
open Context
open Session
open Operators
open Metas
open Patterns
open Telescopes
open Definitions
open Datatypes
open Records
open Pragmas
open Imports

(* [syntax f a (λ x → b) = p₁ x p₂ a p₃ b] puts a notation in scope under the
   operator name [p₁_p₂_p₃_]. Each token of the notation that names an
   argument or a bound variable is a hole; every other token is a name part.
   The notation has the fixity of [f]. *)
let syntax_declaration e token name arguments notation =
  let target_name = text e name in
  let target, fixity =
    match Scope.find e.scope target_name with
    | Some { entity = (Global _ | Constructors _) as entity; fixity } ->
        (entity, fixity)
    | Some _ -> fail e name "a notation needs a defined name"
    | None -> fail e name ("not in scope: " ^ target_name)
  in
  let holes =
    List.concat_map
      (function
        | Parse.Hole hole -> [ hole ]
        | Parse.Binding (binders, body) -> binders @ [ body ])
      arguments
  in
  let names = List.map (text e) holes in
  List.iteri
    (fun index hole ->
      if List.mem (text e hole) (take index names) then
        fail e hole "this name is used for two holes")
    holes;
  let position = Hashtbl.create 8 in
  let previous_part = ref false in
  let pieces =
    List.map
      (fun part ->
        let spelling = text e part in
        if List.mem spelling names then (
          if Hashtbl.mem position spelling then
            fail e part "this hole occurs twice in the notation";
          Hashtbl.add position spelling (Hashtbl.length position);
          previous_part := false;
          "_")
        else (
          if !previous_part then
            unsupported e part "two name parts in a row in a notation";
          previous_part := true;
          spelling))
      notation
  in
  List.iter
    (fun hole ->
      if not (Hashtbl.mem position (text e hole)) then
        fail e hole "the notation does not mention this hole")
    holes;
  let spelling = String.concat "" pieces in
  if Mixfix.notation spelling fixity = None then
    fail e token "a notation needs a name part, and one between any two holes";
  let index hole = Hashtbl.find position (text e hole) in
  let plan =
    List.map
      (function
        | Parse.Hole hole -> ([], index hole)
        | Parse.Binding (binders, body) -> (List.map index binders, index body))
      arguments
  in
  let entry =
    { Scope.entity = Notation { target_name; target; plan }; fixity }
  in
  e.scope <- Scope.add e.scope spelling entry;
  if not e.private_ then e.exports <- Scope.add e.exports spelling entry

let rec collect_fixities e (declarations : Parse.declaration list) =
  List.iter
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Parse.Fixity { associativity; level; names } ->
          let associativity =
            match associativity with
            | Parse.Left -> Mixfix.Left
            | Parse.Right -> Mixfix.Right
            | Parse.Non -> Mixfix.Non
          in
          List.iter
            (fun name ->
              e.fixities <-
                Names.add (text e name)
                  { Mixfix.associativity; level }
                  e.fixities)
            names
      | Parse.Block (_, inner) -> collect_fixities e inner
      | Parse.Record { body = Some body; _ } -> collect_fixities e body
      | _ -> ())
    declarations

(* Elaborate declarations in order. Returns the context in which the names
   they define hide variables of the same name, and those names. *)
let rec declarations_hiding e ctx (list : Parse.declaration list) =
  let fixities = e.fixities in
  collect_fixities e list;
  let ctx = ref ctx in
  let hidden = ref [] in
  let step token =
    (* Outside let, a definition cannot take the name of a variable that is
       bound around it: a pattern variable or a module parameter. *)
    if not e.shadowing then
      List.iter
        (fun name ->
          if local 0 name !ctx.names >= 0 then
            fail e token
              ("duplicate definition of " ^ name
             ^ ": it is a variable bound here"))
        e.defined;
    ctx := hide e.defined !ctx;
    hidden := e.defined @ !hidden;
    e.defined <- []
  in
  let rec loop (list : Parse.declaration list) =
    match list with
    | [] -> ()
    | { decl = Parse.Clause _; _ } :: _ ->
        let rec run clauses = function
          | ({ decl = Parse.Clause clause; token } : Parse.declaration) :: rest
            ->
              run ((token, clause, lhs e !ctx clause) :: clauses) rest
          | rest -> (List.rev clauses, rest)
        in
        let clauses, rest = run [] list in
        define_clauses e !ctx clauses;
        (match clauses with (token, _, _) :: _ -> step token | [] -> ());
        loop rest
    | declaration :: rest ->
        declare_one e !ctx declaration;
        step declaration.token;
        loop rest
  in
  loop list;
  e.fixities <- fixities;
  (!ctx, !hidden)

and declarations e ctx list = fst (declarations_hiding e ctx list)

and declare_one e ctx (declaration : Parse.declaration) =
  let token = declaration.token in
  match declaration.decl with
  | Parse.Clause _ -> raise (Internal "clauses are grouped by the caller")
  | Parse.Fixity _ -> ()
  | Parse.Pragma -> pragma e token
  | Parse.Signature { names; type_; irrelevant; visibility } ->
      if irrelevant then unsupported e token "irrelevant definitions";
      if visibility <> Parse.Explicit then
        fail e token "only record fields can be declared hidden";
      List.iter
        (fun name -> declare_signature e ctx ~postulate:false name type_)
        names
  | Parse.Block (kind, inner) -> (
      match kind with
      | Parse.Postulate ->
          if e.safe then fail e token "postulates are not allowed with --safe";
          List.iter
            (fun (inner : Parse.declaration) ->
              match inner.decl with
              | Parse.Signature { names; type_; _ } ->
                  List.iter
                    (fun name ->
                      declare_signature e ctx ~postulate:true name type_)
                    names
              | _ -> fail e inner.token "only type signatures can be postulated")
            inner
      | Parse.Variable ->
          List.iter
            (fun (inner : Parse.declaration) ->
              match inner.decl with
              | Parse.Signature { names; type_; _ } ->
                  List.iter (fun name -> declare_variable e name type_) names
              | _ ->
                  fail e inner.token
                    "only type signatures can declare generalizable variables")
            inner
      | Parse.Private ->
          let private_ = e.private_ in
          e.private_ <- true;
          ignore (declarations_in_block e ctx inner);
          e.private_ <- private_
      | Parse.Mutual -> mutual e ctx inner
      | Parse.Abstract | Parse.Opaque ->
          unsupported e token "abstract and opaque blocks"
      | Parse.Instance_block -> unsupported e token "instance declarations"
      | Parse.Field ->
          fail e token "a field block belongs in a record declaration")
  | Parse.Data { name; params; signature; constructors } ->
      data e ctx token name params signature constructors
  | Parse.Record { name; params; signature; body } ->
      record
        ~body:(fun over ~prepare qualifier list ->
          enclosed e ~outer:ctx.level ~qualifier ~prepare over list)
        ~between:(fun fielded list ->
          let private_ = e.private_ and pending = e.pending in
          e.private_ <- true;
          e.pending <- [];
          ignore (declarations e fielded list);
          (match e.pending with
          | (_, missing) :: _ ->
              fail e missing ("missing definition of " ^ text e missing)
          | [] -> ());
          e.pending <- pending;
          e.private_ <- private_)
        e ctx token name params signature body
  | Parse.Record_constructor _ | Parse.Record_directive _ ->
      fail e token "this directive belongs in a record declaration"
  | Parse.Module { name; params; body } -> module_ e ctx token name params body
  | Parse.Module_alias { opened; name; params; target; directive } -> (
      (* [module N = M e directive] names what [M] applied to [e] holds after
         the directive. With parameters of its own, [module N Δ = M e], the
         arguments may mention them, and what [N] holds takes them first. *)
      let target, arguments =
        match target.form with
        | Parse.Ident -> (target, [])
        | Parse.Raw_app (({ form = Parse.Ident; _ } as head) :: arguments) ->
            (head, arguments)
        | _ -> fail e target.first "expected a module and its arguments"
      in
      match Scope.find_module e.scope (components e target) with
      | Some contents ->
          let contents =
            match params with
            | [] ->
                let applied =
                  Applied_modules.apply e ctx token contents
                    (apply_directive e token contents directive)
                    arguments
                in
                if arguments = [] && directive.public && ctx.level > 0 then
                  foreign applied
                else applied
            | _ ->
                let mark = Core.meta_count e.core in
                let scope = e.scope and exports = e.exports in
                let declared = e.declared in
                let inner =
                  bind_parameters ~generalize:true ~patterns:true e ctx params
                in
                finish_declaration e mark;
                let applied =
                  Applied_modules.apply e inner token contents
                    (apply_directive e token contents directive)
                    arguments
                in
                e.scope <- scope;
                e.exports <- exports;
                e.declared <- declared;
                retag ctx.level applied
          in
          let path = [ text e name ] in
          e.scope <- Scope.add_module e.scope path contents;
          if not e.private_ then
            e.exports <- Scope.add_module e.exports path contents;
          if opened then merge_scope e ~public:directive.public contents
      | None ->
          fail e target.first
            ("no module " ^ Parse.name_text e.tokens target ^ " in scope"))
  | Parse.Pattern_synonym { name; parameters; body } ->
      let spelling = text e name in
      if Spellings.mem spelling e.declared then
        fail e name ("duplicate definition of " ^ spelling);
      let synonym =
        {
          synonym_name = spelling;
          parameters =
            List.map
              (fun (parameter, visibility) ->
                (text e parameter, visibility_of visibility))
              parameters;
          stands_for = pattern_of e ctx body;
        }
      in
      Synonyms.validate e token synonym;
      declare e spelling (Synonym synonym)
  | Parse.Syntax { name; arguments; notation } ->
      syntax_declaration e token name arguments notation
  | Parse.Import { opened; name; arguments; alias; directive } -> (
      let module_name = Parse.name_text e.tokens name in
      let loaded = e.hooks.load e token module_name in
      let bind (path : string list) contents =
        match path with
        | [ name ] -> bind_module e ~public:false name contents
        | _ -> e.scope <- Scope.add_module e.scope path contents
      in
      if arguments = [] then (
        bind
          (match alias with
          | Some alias -> [ text e alias ]
          | None -> components e name)
          (if opened then loaded else apply_directive e token loaded directive);
        if opened then
          merge_scope e ~public:directive.public
            (apply_directive e token loaded directive))
      else
        (* A file with parameters, given them where it is imported. What is
           opened, and what [as] names, is the file applied to the
           arguments; the file's own name is not bound. *)
        match (opened, alias) with
        | false, None ->
            fail e token
              "an import with arguments needs open, or as and a name for the \
               applied module"
        | _, Some alias ->
            let applied =
              Applied_modules.apply e ctx token loaded loaded arguments
            in
            bind
              [ text e alias ]
              (if opened then applied
               else apply_directive e token applied directive);
            if opened then
              merge_scope e ~public:directive.public
                (apply_directive e token applied directive)
        | true, None ->
            merge_scope e ~public:directive.public
              (Applied_modules.apply e ctx token loaded
                 (apply_directive e token loaded directive)
                 arguments))
  | Parse.Open { name; arguments; directive } -> (
      match Scope.find_module e.scope (components e name) with
      | Some contents ->
          let opened =
            Applied_modules.apply e ctx token contents
              (apply_directive e token contents directive)
              arguments
          in
          merge_scope e ~public:directive.public
            (if arguments = [] && directive.public && ctx.level > 0 then
               foreign opened
             else opened)
      | None ->
          fail e name.first
            ("no module " ^ Parse.name_text e.tokens name ^ " in scope"))

and declarations_in_block e ctx inner =
  (* Keyword blocks share the surrounding scope and pending signatures. The
     names they define hide variables after the block as well. *)
  let defined = e.defined in
  e.defined <- [];
  let ctx, hidden = declarations_hiding e ctx inner in
  e.defined <- hidden @ defined;
  ctx

and mutual e ctx (inner : Parse.declaration list) =
  (* Declare every signature and datatype header first, in source order, then
     check the rest: a body may use a name whose signature comes later. *)
  let fixities = e.fixities in
  collect_fixities e inner;
  let rest =
    List.filter
      (fun (declaration : Parse.declaration) ->
        match declaration.decl with
        | Parse.Signature _ ->
            declare_one e ctx declaration;
            false
        | Parse.Data { name; params; signature = Some signature; _ } ->
            let id =
              data_header e ctx declaration.token name params signature
            in
            e.headers <- id :: e.headers;
            true
        | Parse.Record { name; params; signature = Some signature; _ } ->
            let id =
              data_header e ctx declaration.token name params signature
                ~is_record:true
            in
            e.headers <- id :: e.headers;
            true
        | _ -> true)
      inner
  in
  e.fixities <- fixities;
  ignore (declarations_in_block e (hide e.defined ctx) rest)

(* Elaborate the body of a module and answer what it exports, as seen from
   a context of [outer] slots. [prepare] runs once the body's scope is set
   up and before its first declaration. *)
and enclosed e ~outer ?qualifier ?(prepare = fun () -> ()) inner body =
  let scope = e.scope in
  let exports = e.exports in
  let pending = e.pending in
  let outer_qualifier = e.qualifier in
  let defined = e.defined in
  let declared = e.declared in
  let private_ = e.private_ in
  e.exports <- Scope.empty ();
  e.pending <- [];
  e.declared <- Spellings.of_list [];
  e.private_ <- false;
  (match qualifier with
  | Some name -> e.qualifier <- qualified e name
  | None -> ());
  prepare ();
  ignore (declarations e inner body);
  (match e.pending with
  | (_, missing) :: _ ->
      fail e missing ("missing definition of " ^ text e missing)
  | [] -> ());
  let contents = retag outer e.exports in
  e.scope <- scope;
  e.exports <- exports;
  e.pending <- pending;
  e.qualifier <- outer_qualifier;
  e.defined <- defined;
  e.declared <- declared;
  e.private_ <- private_;
  contents

and module_ e ctx token name params body =
  let mark = Core.meta_count e.core in
  (* The names a pattern in the telescope binds are known inside the module
     and nowhere else. *)
  let scope = e.scope and exports = e.exports in
  let declared = e.declared in
  let inner =
    bind_parameters ~generalize:true ~patterns:true
      ~local:(fun ctx declaration ->
        declare_one e ctx declaration;
        ctx)
      e ctx params
  in
  (* A parameter written without a type, as [{e}], may get its type from
     the body: what the telescope leaves open is due when the module ends. *)
  finish_declaration ~defer:true e mark;
  let limit = Core.meta_count e.core in
  let key = -(mark + 2) in
  if limit > mark then e.deferred <- (key, mark, limit) :: e.deferred;
  let contents =
    enclosed e ~outer:ctx.level
      ?qualifier:
        (Option.map
           (fun (name : Parse.expr) -> Parse.name_text e.tokens name)
           name)
      inner body
  in
  (let own, others =
     List.partition (fun (other, _, _) -> other = key) e.deferred
   in
   e.deferred <- others;
   if own <> [] then
     finish_declaration e (Core.meta_count e.core)
       ~also:(List.map (fun (_, first, last) -> (first, last)) own));
  e.scope <- scope;
  e.exports <- exports;
  e.declared <- declared;
  ignore token;
  match name with
  | Some name ->
      let path = components e name in
      e.scope <- Scope.add_module e.scope path contents;
      if not e.private_ then
        e.exports <- Scope.add_module e.exports path contents
  | None -> merge_scope e ~public:(not e.private_) contents

(* Local definitions are lifted over the whole context and stay private. *)
let local_block ~shadowing e ctx (list : Parse.declaration list) continue =
  let outer = e.shadowing in
  e.shadowing <- shadowing;
  let scope = e.scope in
  let exports = e.exports in
  let pending = e.pending in
  let defined = e.defined in
  let declared = e.declared in
  let private_ = e.private_ in
  e.pending <- [];
  e.defined <- [];
  e.declared <- Spellings.of_list [];
  e.private_ <- true;
  e.nesting <- e.nesting + 1;
  let inner = declarations e ctx list in
  (match e.pending with
  | (_, missing) :: _ ->
      fail e missing ("missing definition of " ^ text e missing)
  | [] -> ());
  e.shadowing <- outer;
  let result = continue inner in
  e.nesting <- e.nesting - 1;
  e.scope <- scope;
  e.exports <- exports;
  e.pending <- pending;
  e.defined <- defined;
  e.declared <- declared;
  e.private_ <- private_;
  result

(* A pattern-matching lambda is an auxiliary function over the context. *)
let extended_lambda e ctx (expr : Parse.expr) expected =
  e.auxiliaries <- e.auxiliaries + 1;
  let name = Printf.sprintf "λ-%d" e.auxiliaries in
  let id = add_function e ctx name (quote e ctx expected) in
  let node patterns body =
    {
      token = expr.first;
      patterns;
      with_patterns = [];
      rewrites = [];
      withs = [];
      body;
      where_ = None;
      children = [];
      used = false;
    }
  in
  let nodes =
    match expr.form with
    | Parse.Absurd_lambda visibility ->
        [
          node
            [
              {
                visibility = visibility_of visibility;
                argument = None;
                pattern = P_absurd expr.first;
                origin = expr.first;
              };
            ]
            None;
        ]
    | Parse.Ext_lambda clauses ->
        List.map
          (fun (clause : Parse.lam_clause) ->
            node
              (List.map
                 (fun atom -> argument_pattern e ctx (Mixfix.Leaf atom))
                 clause.patterns)
              clause.body)
          clauses
    | _ -> raise (Internal "not a pattern-matching lambda")
  in
  define_function e ctx id expr.first nodes;
  fst (Heads.global_reference e ctx id ctx.level)
