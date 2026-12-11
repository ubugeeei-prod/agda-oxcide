open Core
open Context
open Session

(* Running metaprograms: Agda's [unquote] and its interpreter of the TC
   monad, [Agda.TypeChecking.Unquote]. A TC computation is a value whose
   head is one of the operations that Agda.Builtin.Reflection binds; the
   interpreter reduces it to that head and performs the operation. Every
   term it builds from a reflected term is checked by the ordinary
   elaborator, so unquoting never bypasses the checker. Each step is charged
   to the core's step budget, which bounds the work, and an exhausted budget
   stays a resource failure. An operation that agx does not implement is
   refused as unsupported. *)

(* A failure of the computation: Agda's [typeError], a failed [unify], or a
   type error while checking an unquoted term. [catchTC] recovers from it. *)
exception Failed of string

type run = {
  e : state;
  token : int;
  kit : Quotation.kit;
  (* The holes that this run gave the computation, by metavariable: their
     term, their type, and the size of the context they belong to. *)
  holes : (int, term * value * int) Hashtbl.t;
  unit : int;
  operations : (int * string) list;
}

let need e token name =
  match builtin e name with
  | Some id -> id
  | None ->
      fail e token
        ("unquote needs the " ^ name ^ " builtin (Agda.Builtin.Reflection)")

(* A value with the fields of a constructor in order: the core keeps them
   last first. *)
let view r value =
  match Core.force r.e.core value with
  | VCon (id, fields) -> VCon (id, List.rev fields)
  | value -> value

let non_canonical r what =
  fail r.e r.token ("Cannot unquote non-canonical " ^ what)

let arguments r spine =
  List.rev_map
    (function
      | EApp value -> value
      | EProj _ -> non_canonical r "type checking computation")
    spine

(* The items of a reflected list. *)
let rec items r value =
  tick r.e.core;
  match view r value with
  | VCon (nil, []) when nil = r.kit.nil -> []
  | VCon (cons, [ item; rest ]) when cons = r.kit.cons -> item :: items r rest
  | _ -> non_canonical r "list"

let natural r value =
  match view r value with
  | VLit (Nat number) -> number
  | _ -> non_canonical r "natural number"

let name r value =
  match view r value with VLit (Name id) -> id | _ -> non_canonical r "name"

let visibility r value =
  match view r value with
  | VCon (id, []) when id = r.kit.visible -> Explicit
  | VCon (id, []) when id = r.kit.hidden -> Implicit
  | VCon (id, []) when id = r.kit.instance -> Instance
  | _ -> non_canonical r "visibility"

(* The visibility of a reflected [arg-info]. agx checks relevant arguments
   of quantity ω only. *)
let argument_info r value =
  match view r value with
  | VCon (_, [ visibility_value; modality ]) -> (
      match view r modality with
      | VCon (_, [ relevance; quantity ]) -> (
          match (view r relevance, view r quantity) with
          | VCon (relevant, []), VCon (omega, [])
            when relevant = r.kit.relevant && omega = r.kit.quantity ->
              visibility r visibility_value
          | _ ->
              unsupported r.e r.token
                "unquoting an irrelevant or erased argument")
      | _ -> non_canonical r "modality")
  | _ -> non_canonical r "argument information"

let short_name name =
  List.nth
    (String.split_on_char '.' name)
    (List.length (String.split_on_char '.' name) - 1)

let placeholder token =
  { Parse.first = token; last = token; form = Parse.Underscore }

(* A reflected term as a term of type [expected] in [ctx], checked by the
   elaborator as Agda checks the abstract syntax it unquotes to. *)
let rec unreflect r ctx value expected =
  let e = r.e and kit = r.kit in
  tick e.core;
  let typed term type_ =
    Session.unify e ctx r.token type_ expected;
    term
  in
  match view r value with
  | VCon (id, [ index; spine ]) when id = kit.var ->
      let index = natural r index in
      if index >= ctx.level then
        raise (Failed "a reflected variable is out of scope");
      apply r ctx (var index) (List.nth ctx.types index) spine expected
  | VCon (id, [ defined; spine ]) when id = kit.def ->
      let id = name r defined in
      (match (Core.global e.core id).definition with
      | Constructor _ -> raise (Failed "def applied to a constructor")
      | _ -> ());
      let term, type_ =
        global_reference e ctx id
          (Quotation.free_parameters e { kit with outer = ctx.level } id)
      in
      apply r ctx term type_ spine expected
  | VCon (id, [ constructor; spine ]) when id = kit.con -> (
      let id = name r constructor in
      match (Core.global e.core id).definition with
      | Constructor _ ->
          Heads.check_constructor ~apply:Expression.apply_arguments
            ~check:Expression.check_argument e ctx r.token
            ~use:(Written_use r.token) [ id ]
            (List.map (argument r) (items r spine))
            expected
      | _ -> raise (Failed "con applied to a name that is no constructor"))
  | VCon (id, [ visibility_value; abstraction ]) when id = kit.lam -> (
      let visibility = visibility r visibility_value in
      match (Core.force e.core expected, view r abstraction) with
      | VPi (binder, domain, closure), _
        when binder.visibility <> visibility && binder.visibility <> Explicit ->
          (* A hidden lambda is inserted, as for written lambdas. *)
          let inner = bind e ctx "" binder domain in
          Lam
            ( binder,
              unreflect r inner value
                (Core.instantiate e.core closure (VRigid (ctx.level, []))) )
      | VPi (binder, domain, closure), VCon (_, [ text; body ])
        when binder.visibility = visibility ->
          let binder = { binder with name = text_of r text } in
          let inner = bind e ctx binder.name binder domain in
          Lam
            ( binder,
              unreflect r inner body
                (Core.instantiate e.core closure (VRigid (ctx.level, []))) )
      | _ ->
          unsupported e r.token "unquoting a lambda without its function type")
  | VCon (id, [ domain; codomain ]) when id = kit.pi -> (
      match (view r domain, view r codomain) with
      | VCon (_, [ info; domain ]), VCon (_, [ text; codomain ]) ->
          let binder =
            {
              name = text_of r text;
              visibility = argument_info r info;
              irrelevant = false;
              erased = false;
            }
          in
          let domain, domain_sort = type_of r ctx domain in
          let inner = bind e ctx binder.name binder (eval e ctx domain) in
          let codomain, codomain_sort = type_of r inner codomain in
          typed
            (Pi (binder, domain, codomain))
            (VSort (Core.pi_sort e.core ctx.level domain_sort codomain_sort))
      | _ -> non_canonical r "function type")
  | VCon (id, [ sort ]) when id = kit.sort -> (
      match view r sort with
      | VCon (id, [ level ]) when id = kit.sort_set ->
          let level = unreflect r ctx level (VDef (Core.level_type, [])) in
          typed (Sort (Universe level))
            (VSort (VUniverse (Core.level_successor e.core (eval e ctx level))))
      | VCon (id, [ number ]) when id = kit.sort_lit ->
          let number = natural r number in
          let rec level count =
            if count = 0 then Def Core.level_zero
            else App (Def Core.level_suc, level (count - 1))
          in
          if number > 1_000_000 then raise (Resource_exhausted Literal);
          typed
            (Sort (Universe (level number)))
            (VSort (VUniverse (VLevel (number + 1, []))))
      | _ -> unsupported e r.token "unquoting this sort")
  | VCon (id, [ literal ]) when id = kit.lit -> (
      let literal_type builtin_name = VDef (need e r.token builtin_name, []) in
      match view r literal with
      | VCon (id, [ value ]) -> (
          match view r value with
          | VLit (Nat _ as literal) when id = kit.literal_nat ->
              typed (Lit literal) (literal_type "NATURAL")
          | VLit (Text _ as literal) when id = kit.literal_string ->
              typed (Lit literal) (literal_type "STRING")
          | VLit (Character _ as literal) when id = kit.literal_char ->
              typed (Lit literal) (literal_type "CHAR")
          | VLit (Name _ as literal) when id = kit.literal_name ->
              typed (Lit literal) (literal_type "QNAME")
          (* Agda 2.8.0 fails internally on a reflected word literal, and
             agx has no float literals. *)
          | _ -> unsupported e r.token "unquoting this literal")
      | _ -> non_canonical r "literal")
  | VCon (id, [ meta; spine ]) when id = kit.meta -> (
      let hole =
        match (view r meta, items r spine) with
        | VLit (Metavariable meta), [] -> Hashtbl.find_opt r.holes meta
        | _ -> None
      in
      match hole with
      | Some (term, type_, level) when level = ctx.level -> typed term type_
      | _ ->
          unsupported e r.token
            "unquoting a metavariable other than the hole of the tactic")
  | VCon (id, []) when id = kit.unknown ->
      Metas.typed_meta e ctx r.token expected
  | VCon _ -> unsupported e r.token "unquoting a pattern-matching lambda"
  | _ -> non_canonical r "term"

and text_of r value =
  match view r value with
  | VLit (Text (bytes, start)) -> Core.text_contents bytes start
  | _ -> non_canonical r "string"

(* A reflected type, in a universe whose level is inferred. *)
and type_of r ctx value =
  let e = r.e in
  let level = Metas.typed_meta e ctx r.token (VDef (Core.level_type, [])) in
  let sort = VUniverse (eval e ctx level) in
  (unreflect r ctx value (VSort sort), sort)

and argument r value =
  match view r value with
  | VCon (id, [ info; item ]) when id = r.kit.arg ->
      {
        Operators.arg_visibility = argument_info r info;
        arg_name = None;
        arg_tree = Mixfix.Leaf (placeholder r.token);
        arg_binders = [];
        arg_checker = Some (fun ctx expected -> unreflect r ctx item expected);
      }
  | _ -> non_canonical r "argument"

and apply r ctx term type_ spine expected =
  Heads.check_application ~check:Expression.check_argument
    ~apply:Expression.apply_arguments r.e ctx r.token term type_
    (List.map (argument r) (items r spine))
    expected

(* Agda's error message for [typeError]: the parts side by side. *)
let message r ctx parts =
  String.concat ""
    (List.map
       (fun part ->
         match view r part with
         | VCon (_, [ value ]) -> (
             match view r value with
             | VLit (Text (bytes, start)) -> Core.text_contents bytes start
             | VLit (Name id) -> short_name (Core.global r.e.core id).name
             | value -> show r.e ctx value)
         | _ -> non_canonical r "error part")
       (items r parts))

(* A type error of the elaborator, which [catchTC] recovers from, and not a
   refusal of something agx does not support. *)
let recoverable (diagnostic : diagnostic) =
  not (String.starts_with ~prefix:"unsupported:" diagnostic.message)

let rec run r ctx computation continuations =
  let e = r.e in
  tick e.core;
  match Core.force e.core computation with
  | VDef (id, spine) -> (
      match (List.assoc_opt id r.operations, arguments r spine) with
      | Some "AGDATCMRETURN", [ _; _; value ] ->
          proceed r ctx value continuations
      | Some "AGDATCMBIND", [ _; _; _; _; first; next ] ->
          run r ctx first (next :: continuations)
      | Some "AGDATCMUNIFY", [ left; right ] ->
          unify r ctx left right;
          proceed r ctx (VCon (r.unit, [])) continuations
      | Some "AGDATCMTYPEERROR", [ _; _; parts ] ->
          raise (Failed (message r ctx parts))
      | Some "AGDATCMCATCHERROR", [ _; _; first; handler ] ->
          proceed r ctx (catch r ctx first handler) continuations
      | Some _, _ ->
          unsupported e r.token
            ("the TC operation " ^ short_name (Core.global e.core id).name)
      | None, _ -> non_canonical r "type checking computation")
  | _ -> non_canonical r "type checking computation"

and proceed r ctx value = function
  | [] -> value
  | next :: rest -> run r ctx (Core.apply r.e.core next value) rest

(* Agda's [tcUnify]: the left side is inferred, the right side is checked
   against its type, and the two are made equal. *)
and unify r ctx left right =
  let e = r.e in
  let type_ = eval e ctx (fresh_meta e ctx) in
  let left = unreflect r ctx left type_ in
  let right = unreflect r ctx right type_ in
  try Core.equate e.core ctx.level (eval e ctx left) (eval e ctx right)
  with Mismatch ->
    raise
      (Failed
         (show e ctx (eval e ctx left) ^ " != " ^ show e ctx (eval e ctx right)))

(* [catchTC first handler]: the effects of a failed [first] are undone, as
   Agda restores its state. A computation that leaves constraints behind is
   refused, since whether it fails is not settled. *)
and catch r ctx first handler =
  let e = r.e in
  let result = ref None in
  let obligations = e.obligations
  and constructor_obligations = e.constructor_obligations
  and instance_obligations = e.instance_obligations
  and erased_instances = e.erased_instances
  and warnings = e.warnings in
  let restore () =
    e.obligations <- obligations;
    e.constructor_obligations <- constructor_obligations;
    e.instance_obligations <- instance_obligations;
    e.erased_instances <- erased_instances;
    e.warnings <- warnings
  in
  match
    Core.trial ~commit:true r.e.core (fun () ->
        try result := Some (run r ctx first []) with
        | Failed _ -> raise Mismatch
        | Error diagnostic when recoverable diagnostic -> raise Mismatch)
  with
  | Fits -> Option.get !result
  | Different ->
      restore ();
      run r ctx handler []
  | Waits ->
      unsupported r.e r.token "catchTC of a computation that leaves constraints"

(* [unquote tactic] against [expected]: the tactic, of type [Term → TC ⊤], is
   run on a new hole of type [expected], which is the result. *)
let unquote e ctx token tactic expected =
  let term_type = need e token "AGDATERM" and tc = need e token "AGDATCM" in
  let unit_type = need e token "UNIT" in
  let kit = Quotation.kit e token ~outer:ctx.level in
  let operations =
    List.filter_map
      (fun operation ->
        Option.map (fun id -> (id, operation)) (builtin e operation))
      Pragmas.reflection_operations
  in
  let tactic_type =
    Pi
      ( Core.explicit "_",
        Def term_type,
        App (App (Def tc, Def Core.level_zero), Def unit_type) )
  in
  let tactic = Expression.check_tree e ctx tactic (eval e ctx tactic_type) in
  let meta = Core.meta_count e.core in
  let hole = Metas.typed_meta e ctx token expected in
  let r =
    {
      e;
      token;
      kit;
      holes = Hashtbl.create 1;
      unit = (Core.datatype_info e.core unit_type).constructors.(0);
      operations;
    }
  in
  Hashtbl.replace r.holes meta (hole, expected, ctx.level);
  let reflected =
    App (App (Con kit.meta, Lit (Metavariable meta)), Con kit.nil)
  in
  (try
     ignore
       (run r ctx
          (Core.apply e.core (eval e ctx tactic) (eval e ctx reflected))
          [])
   with Failed message -> fail e token message);
  hole
