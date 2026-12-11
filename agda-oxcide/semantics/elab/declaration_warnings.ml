open Session

(* Agda's nicifier and fixity pass read each block of declarations before
   checking it: a module body, a where block, a let block. Their warnings
   depend only on the syntax, so they are found by one pass over the file. *)

let empty_block (kind : Parse.block) : (Warnings.name * string) option =
  match kind with
  | Private -> Some (EmptyPrivate, "Empty private block.")
  | Abstract -> Some (EmptyAbstract, "Empty abstract block.")
  | Instance_block -> Some (EmptyInstance, "Empty instance block.")
  | Mutual -> Some (EmptyMutual, "Empty mutual block.")
  | Postulate -> Some (EmptyPostulate, "Empty postulate block.")
  | Primitive -> Some (EmptyPrimitive, "Empty primitive block.")
  | Variable -> Some (EmptyGeneralize, "Empty variable block.")
  | Field -> Some (EmptyField, "Empty field block.")
  | Macro -> Some (EmptyMacro, "Empty macro block.")
  | Opaque | Overlap -> None

(* Agda's [mkPrivate] changes something: the block declares a name that is
   not already private. A nested private block has made its names private. *)
let rec privatizes (declarations : Parse.declaration list) =
  List.exists
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Signature _ | Module _ | Module_alias _ | Pattern_synonym _ | Unquote _
        ->
          true
      | Data { signature; _ } | Record { signature; _ } -> signature <> None
      (* A definition by clauses alone declares its name. *)
      | Clause _ -> true
      | Block (Private, _) -> false
      | Block ((Postulate | Primitive | Variable | Field), inner) -> inner <> []
      | Block (_, inner) -> privatizes inner
      | _ -> false)
    declarations

(* Agda's [mkAbstract] changes something: a definition by clauses or of a
   datatype or record that is not abstract yet, or a where block, which
   inherits the abstract mode. *)
let rec abstracts ~already (declarations : Parse.declaration list) =
  List.exists
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Clause { where_; _ } -> (not already) || where_ <> None
      | Data { constructors = Some _; _ } | Record { body = Some _; _ } ->
          not already
      | Unquote _ -> true
      | Block (Abstract, inner) -> abstracts ~already:true inner
      | Block (_, inner) -> abstracts ~already inner
      | _ -> false)
    declarations

(* Agda's [mkInstance] changes something: a type signature or postulate that
   is not an instance yet, or a definition without a signature, which
   introduces its name as the standard library's [instance x = e] does. *)
let rec instantiates ~already (declarations : Parse.declaration list) =
  List.exists
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Signature _ | Clause _ | Unquote _ -> not already
      | Block (Instance_block, inner) -> instantiates ~already:true inner
      | Block ((Postulate | Mutual | Abstract | Private | Opaque), inner) ->
          instantiates ~already inner
      | _ -> false)
    declarations

(* The builtins that declare the name they bind, [isBuiltinNoDef]. *)
let declaring_builtins =
  [
    "SIZEUNIV";
    "SIZE";
    "SIZELT";
    "SIZESUC";
    "SIZEINF";
    "SIZEMAX";
    "CUBEINTERVALUNIV";
    "INTERVAL";
    "PARTIAL";
    "PARTIALP";
    "ISONE";
    "SUB";
    "IZERO";
    "IONE";
    "PROP";
    "TYPE";
    "STRICTSET";
    "PROPOMEGA";
    "SETOMEGA";
    "STRICTSETOMEGA";
    "LEVELUNIV";
  ]

let pragma_words e token =
  let text = text e token in
  if String.length text < 6 then []
  else
    String.sub text 3 (String.length text - 6)
    |> String.map (function '\n' | '\r' | '\t' -> ' ' | c -> c)
    |> String.split_on_char ' '
    |> List.filter (fun word -> word <> "")

(* Agda's [declaredNames]: the names a block declares in its own scope. *)
let rec declared e (declarations : Parse.declaration list) =
  List.concat_map
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Signature { names; _ } -> List.map (text e) names
      | Unquote { names; _ } -> List.map (text e) names
      | Clause
          { lhs = { form = Ident; first; _ }; rewrites = []; withs = []; _ } ->
          [ text e first ]
      (* Without a type, [data D where] and [record R where] complete an
         earlier signature and declare only their constructors. *)
      | Data { name; constructors; signature; _ } ->
          let constructors =
            declared e (Option.value constructors ~default:[])
          in
          if signature = None then constructors else text e name :: constructors
      | Record { name; body; signature; _ } ->
          (if signature = None then [] else [ text e name ])
          @ List.filter_map
              (fun (inner : Parse.declaration) ->
                match inner.decl with
                | Record_constructor constructor -> Some (text e constructor)
                | _ -> None)
              (Option.value body ~default:[])
      | Pattern_synonym { name; _ } -> [ text e name ]
      | Block (_, inner) -> declared e inner
      | Pragma -> (
          match pragma_words e declaration.token with
          | [ "BUILTIN"; builtin; name ]
            when List.mem builtin declaring_builtins ->
              [ name ]
          | _ -> [])
      | _ -> [])
    declarations

(* Agda's [fixitiesAndPolarities']: the fixity and syntax declarations of a
   block, looking into keyword blocks. *)
let rec fixities (declarations : Parse.declaration list) =
  List.concat_map
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Fixity { names; _ } -> names
      | Syntax { name; _ } -> [ name ]
      | Block (_, inner) -> fixities inner
      | _ -> [])
    declarations

let unknown_fixities e declarations =
  let declared = declared e declarations in
  let unknown =
    List.sort_uniq String.compare
      (List.filter
         (fun name -> not (List.mem name declared))
         (List.map (text e) (fixities declarations)))
  in
  match
    List.find_opt
      (fun name -> List.mem (text e name) unknown)
      (fixities declarations)
  with
  | None -> ()
  | Some token ->
      warn e token UnknownNamesInFixityDecl
        ("The following names are not declared in the same scope as their \
          syntax or fixity declaration (i.e., either not in scope at all, \
          imported from another module, or declared in a super module): "
       ^ String.concat ", " unknown)

let iter_openings action (declarations : Parse.declaration list) =
  List.iter
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Open { directive; _ } | Import { directive; _ } ->
          action declaration directive
      | _ -> ())
    declarations

let open_or_import (declaration : Parse.declaration) =
  match declaration.decl with Import _ -> "`import'" | _ -> "`open'"

(* [where] says what kind of where block the declarations are in, if any:
   Agda inserts [private] around an anonymous one. *)
let rec block e ~where (declarations : Parse.declaration list) =
  List.iter (declaration e ~where) declarations;
  unknown_fixities e declarations

and declaration e ~where (d : Parse.declaration) =
  let token = d.token in
  match d.decl with
  | Block (kind, []) ->
      Option.iter
        (fun (warning, message) -> warn e token warning message)
        (empty_block kind)
  | Block (kind, inner) -> (
      (* The nicifier treats a block's contents before the block. *)
      List.iter (declaration e ~where) inner;
      match kind with
      | Private ->
          iter_openings
            (fun _ directive ->
              Option.iter
                (fun public_token ->
                  warn e public_token OpenImportPrivate
                    "`private' does not have any effect on `open public' so \
                     better place this statement outside of the private block")
                directive.public_keyword)
            inner;
          if where = `Anonymous || not (privatizes inner) then
            warn e token UselessPrivate
              "Using private here has no effect. Private applies only to \
               declarations that introduce new identifiers into the module, \
               like type signatures and data, record, and module declarations."
      | Abstract ->
          iter_openings
            (fun (inner : Parse.declaration) _ ->
              warn e inner.token OpenImportAbstract
                ("`abstract' does not have any effect on "
               ^ open_or_import inner
               ^ " so better place this statement outside of the abstract block"
                ))
            inner;
          if not (abstracts ~already:false inner) then
            warn e token UselessAbstract
              "Using abstract here has no effect. Abstract applies to only \
               definitions like data definitions, record type definitions and \
               function clauses."
      | Instance_block ->
          (* In a record, [instance constructor c] is a directive. *)
          let directive (inner : Parse.declaration) =
            match inner.decl with
            | Record_constructor _ | Record_directive _ -> true
            | _ -> false
          in
          if
            (not (List.exists directive inner))
            && not (instantiates ~already:false inner)
          then
            warn e token UselessInstance
              "Using instance here has no effect. Instance applies only to \
               declarations that introduce new identifiers into the module, \
               like type signatures and axioms."
      | Variable ->
          List.iter
            (fun (inner : Parse.declaration) ->
              match inner.decl with
              | Signature { visibility = Implicit; names; _ } ->
                  List.iter
                    (fun name ->
                      warn e name HiddenGeneralize
                        "Declaring a variable as hidden has no effect in a \
                         variable block. Generalization never introduces \
                         visible arguments.")
                    names
              | _ -> ())
            inner
      | _ -> ())
  | _ -> nested e ~where d

(* The blocks that a declaration holds of its own. *)
and nested e ~where (declaration : Parse.declaration) =
  (* agx does not check the type of an instance constructor or field as Agda
     does when it registers an instance. *)
  let instances (declarations : Parse.declaration list) =
    List.iter
      (fun (inner : Parse.declaration) ->
        match inner.decl with
        | Block (Instance_block, _) ->
            undecided e inner.token InstanceWithExplicitArg;
            undecided e inner.token WrongInstanceDeclaration
        | _ -> ())
      declarations
  in
  match declaration.decl with
  | Block _ -> ()
  | Data { constructors = Some constructors; _ } -> instances constructors
  | Module { body; params; _ } ->
      List.iter (binding e ~where) params;
      block e ~where body
  | Module_alias { params; _ } -> List.iter (binding e ~where) params
  | Record { body = Some body; params; _ } ->
      instances body;
      List.iter (binding e ~where) params;
      block e ~where body
  | Clause clause -> (
      expression e ~where clause.lhs;
      List.iter (expression e ~where) clause.rewrites;
      List.iter
        (fun (with_ : Parse.with_expr) -> expression e ~where with_.expression)
        clause.withs;
      Option.iter (expression e ~where) clause.rhs;
      match clause.where_ with
      | None -> ()
      | Some (Local_where []) | Some (Named_where { body = []; _ }) ->
          warn e declaration.token EmptyWhere "Empty `where' block (ignored)"
      | Some (Local_where body) -> block e ~where:`Anonymous body
      | Some (Named_where { body; _ }) -> block e ~where:`Named body)
  | Signature { type_; _ } -> expression e ~where type_
  | _ -> ()

and binding e ~where (binding : Parse.binding) =
  Option.iter (expression e ~where) binding.type_

(* Let blocks in expressions are blocks of their own. *)
and expression e ~where (expr : Parse.expr) =
  let expression = expression e ~where in
  match expr.form with
  | Let (declarations, body) ->
      block e ~where declarations;
      expression body
  | Raw_app exprs -> List.iter expression exprs
  | Paren inner
  | Braces inner
  | Double_braces inner
  | Named (_, inner)
  | Dot inner
  | As (_, inner)
  | Idiom inner ->
      expression inner
  | Lambda (bindings, body) | Pi (bindings, body) ->
      List.iter (binding e ~where) bindings;
      expression body
  | Arrow (domain, codomain)
  | Erased_arrow (_, domain, codomain)
  | Equal (domain, codomain) ->
      expression domain;
      expression codomain
  | Ext_lambda clauses ->
      List.iter
        (fun (clause : Parse.lam_clause) ->
          List.iter expression clause.patterns;
          Option.iter expression clause.body)
        clauses
  | Record_expr fields -> List.iter (fun (_, value) -> expression value) fields
  | Record_update (record, fields) ->
      expression record;
      List.iter (fun (_, value) -> expression value) fields
  | Record_from_modules (fields, _) ->
      List.iter (fun (_, value) -> expression value) fields
  | Do (statements, last) ->
      List.iter
        (function
          | Parse.Do_then value -> expression value
          | Do_let (_, declarations) -> block e ~where declarations
          | Do_bind { value; _ } -> expression value
          | Do_match { pattern; value; alternatives; _ } ->
              expression pattern;
              expression value;
              List.iter
                (fun (clause : Parse.lam_clause) ->
                  List.iter expression clause.patterns;
                  Option.iter expression clause.body)
                alternatives)
        statements;
      expression last
  | Ident | Literal | Question | Underscore | Absurd_lambda _ | Absurd
  | Ellipsis | Quote | Float ->
      ()

let check e (file : Parse.t) =
  block e ~where:`None (Parse.preamble file @ Parse.declarations file)
