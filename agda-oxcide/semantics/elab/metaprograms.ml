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
  pattern_lambda : int Lazy.t;
  (* Whether the computation was given a value that agx withholds, such as
     a type from [getContext]. *)
  mutable withheld : bool;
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

(* A value that is not canonical. One that waits for a metavariable is a
   computation Agda postpones until the metavariable is solved; agx refuses
   it. *)
let non_canonical r ?value what =
  if r.withheld then
    unsupported r.e r.token "a metaprogram that inspects a type from getContext";
  (match value with
  | Some (VFlex _) ->
      unsupported r.e r.token "a metaprogram that waits for a metavariable"
  | Some (VBlocked (_, _, blocker)) when blocker >= 0 ->
      unsupported r.e r.token "a metaprogram that waits for a metavariable"
  | _ -> ());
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
  | value -> non_canonical r ~value "list"

let natural r value =
  match view r value with
  | VLit (Nat number) -> number
  | value -> non_canonical r ~value "natural number"

let name r value =
  match view r value with
  | VLit (Name name) ->
      let e = r.e in
      (match name with
      | Copied_name { erased = true; spelling; _ } when e.compile_time = 0 ->
          fail e r.token
            ("[DefinitionIsErased] Identifier " ^ spelling
           ^ " is declared erased, so it cannot be used here")
      | _ -> ());
      let id = Core.name_target name in
      Heads.erased_use e r.token id;
      id
  | value -> non_canonical r ~value "name"

let visibility r value =
  match view r value with
  | VCon (id, []) when id = r.kit.visible -> Explicit
  | VCon (id, []) when id = r.kit.hidden -> Implicit
  | VCon (id, []) when id = r.kit.instance -> Instance
  | value -> non_canonical r ~value "visibility"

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
  | VCon (id, [ index; spine ]) when id = kit.var -> (
      (* Agda numbers the variables of the context only. *)
      match Quotation.agx_index ctx.level ctx.env (natural r index) with
      | Some index ->
          apply r ctx (var index) (List.nth ctx.types index) spine expected
      | None -> raise (Failed "a reflected variable is out of scope"))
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
              tactic = None;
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
          | _
            when not
                   (id = kit.literal_nat || id = kit.literal_string
                  || id = kit.literal_char || id = kit.literal_name) ->
              unsupported e r.token "unquoting this literal"
          | value -> non_canonical r ~value "literal")
      | value -> non_canonical r ~value "literal")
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
  | VCon (id, [ clauses; spine ]) when id = Lazy.force r.pattern_lambda ->
      absurd_lambda r ctx (items r clauses) (items r spine) expected
  | value -> non_canonical r ~value "term"

(* [pat-lam] with one absurd clause of one absurd pattern: [λ ()], or its
   hidden or instance form, checked as the written lambda is. Any other
   pattern-matching lambda is refused. *)
and absurd_lambda r ctx clauses spine expected =
  let e = r.e in
  let absurd_clause = need e r.token "AGDACLAUSEABSURD"
  and absurd_pattern = need e r.token "AGDAPATABSURD" in
  match (List.map (view r) clauses, spine) with
  | [ VCon (clause, [ _; patterns ]) ], [] when clause = absurd_clause -> (
      match List.map (view r) (items r patterns) with
      | [ VCon (arg, [ info; pattern ]) ] when arg = r.kit.arg -> (
          match view r pattern with
          | VCon (id, [ _ ]) when id = absurd_pattern ->
              let absurd = { (placeholder r.token) with form = Parse.Absurd } in
              let pattern =
                match argument_info r info with
                | Explicit -> absurd
                | Implicit -> { absurd with form = Parse.Braces absurd }
                | Instance -> { absurd with form = Parse.Double_braces absurd }
              in
              (* A written [λ { () }]: it waits for its domain as Agda's
                 postponed lambda does. *)
              Expression.check e ctx
                {
                  absurd with
                  form =
                    Parse.Ext_lambda [ { patterns = [ pattern ]; body = None } ];
                }
                expected
          | _ -> unsupported e r.token "unquoting a pattern-matching lambda")
      | _ -> unsupported e r.token "unquoting a pattern-matching lambda")
  | _ -> unsupported e r.token "unquoting a pattern-matching lambda"

and text_of r value =
  match view r value with
  | VLit (Text (bytes, start)) -> Core.text_contents bytes start
  | value -> non_canonical r ~value "string"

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
        arg_tree = Mixfix.Leaf (stand_in r item);
        arg_binders = [];
        arg_checker = Some (fun ctx expected -> unreflect r ctx item expected);
      }
  | value -> non_canonical r ~value "argument"

(* What the application checker sees of a reflected argument: a
   pattern-matching lambda is a lambda, which it checks once the arguments
   after it have settled its domain, as Agda postpones it; anything else is
   an underscore. *)
and stand_in r item =
  match view r item with
  | VCon (id, _) when id = Lazy.force r.pattern_lambda ->
      { (placeholder r.token) with form = Parse.Ext_lambda [] }
  | _ -> placeholder r.token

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
             | VLit (Name (Defined_name id)) ->
                 short_name (Core.global r.e.core id).name
             | VLit (Name (Copied_name { spelling; _ })) -> short_name spelling
             | _ when r.withheld ->
                 unsupported r.e r.token
                   "a metaprogram that shows a term after getContext"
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
      | Some "AGDATCMGETCONTEXT", [] ->
          proceed r ctx (eval e ctx (context r ctx)) continuations
      | Some _, _ ->
          unsupported e r.token
            ("the TC operation " ^ short_name (Core.global e.core id).name)
      | None, _ -> non_canonical r "type checking computation")
  | value -> non_canonical r ~value "type checking computation"

and proceed r ctx value = function
  | [] -> value
  | next :: rest -> run r ctx (Core.apply r.e.core next value) rest

(* Agda's [getContext]: the variables of the context, innermost first. A
   slot that a clause defines to a value is not a variable. The names and
   argument information are Agda's. The types are withheld: Agda reflects
   each as the unreduced term it holds, and agx holds evaluated types, so
   [IsJust nothing] would be [⊥]. A withheld type is a stand-in that no
   computation can take apart, and once one is handed out, any computation
   that is not canonical is refused rather than rejected. *)
and context r ctx =
  let e = r.e in
  let pair =
    (Core.datatype_info e.core (need e r.token "SIGMA")).constructors.(0)
  in
  let rec entries slot binders telescope env =
    match (binders, telescope, env) with
    | (binder : binder) :: binders, type_ :: telescope, value :: env -> (
        tick e.core;
        let rest () = entries (slot - 1) binders telescope env in
        match value with
        | VRigid (found, []) when found = slot ->
            ignore type_;
            r.withheld <- true;
            let name = if binder.name = "" then "_" else binder.name in
            Quotation.construct pair
              [
                Lit (Core.text name);
                Quotation.arg r.kit binder (Def Core.erased);
              ]
            :: rest ()
        | _ -> rest ())
    | _ -> []
  in
  Quotation.list r.kit
    (entries (ctx.level - 1) ctx.binders ctx.telescope ctx.env)

(* Agda's [tcUnify]: the left side is inferred, the right side is checked
   against its type, and the two are made equal. *)
and unify r ctx left right =
  let e = r.e in
  let type_ = eval e ctx (fresh_meta e ctx) in
  let left = unreflect r ctx left type_ in
  let right = unreflect r ctx right type_ in
  (try Core.equate e.core ctx.level (eval e ctx left) (eval e ctx right)
   with Mismatch ->
     raise
       (Failed
          (show e ctx (eval e ctx left) ^ " != " ^ show e ctx (eval e ctx right))));
  remember r ctx left right;
  remember r ctx right left

(* Keep the term that [unify] gave a hole, for [quoteTerm]. *)
and remember r ctx hole term =
  match Core.spine_view [] hole with
  | Meta meta, _ -> (
      match Hashtbl.find_opt r.holes meta with
      | Some (written, _, _) when written == hole ->
          r.e.unquoted <-
            (meta, (hole, term, ctx.level))
            :: List.remove_assoc meta r.e.unquoted
      | _ -> ())
  | _ -> ()

(* Check what the computation left that can be checked now: the types of
   the solutions it found and the lambdas whose domains they settled. Agda
   checks both at once, inside [catchTC]; agx defers them. The obligations
   from before the computation, [earlier] and [constructors], are left for
   later. *)
and settle_new r earlier constructors =
  let e = r.e in
  (* New obligations are put in front of the earlier ones. *)
  let rec fresh earlier = function
    | obligations when obligations == earlier -> []
    | obligation :: rest -> obligation :: fresh earlier rest
    | [] -> []
  in
  e.obligations <- fresh earlier e.obligations;
  Fun.protect
    ~finally:(fun () -> e.obligations <- e.obligations @ earlier)
    (fun () -> Metas.settle e);
  e.constructor_obligations <- fresh constructors e.constructor_obligations;
  Fun.protect
    ~finally:(fun () ->
      e.constructor_obligations <- e.constructor_obligations @ constructors)
    (fun () -> ignore (Metas.settle_constructors e))

(* [catchTC first handler]: the effects of a failed [first] are undone, as
   Agda restores its state. A computation that leaves constraints behind is
   refused, since whether it fails is not settled. *)
and catch r ctx first handler =
  let e = r.e in
  let result = ref None in
  let obligations = e.obligations
  and unquoted = e.unquoted
  and constructor_obligations = e.constructor_obligations
  and instance_obligations = e.instance_obligations
  and warnings = e.warnings in
  let restore () =
    e.obligations <- obligations;
    e.unquoted <- unquoted;
    e.constructor_obligations <- constructor_obligations;
    e.instance_obligations <- instance_obligations;
    e.warnings <- warnings
  in
  match
    Core.trial ~commit:true r.e.core (fun () ->
        try
          result := Some (run r ctx first []);
          settle_new r obligations constructor_obligations
        with
        | Failed _ -> raise Mismatch
        | Error diagnostic when recoverable diagnostic -> raise Mismatch)
  with
  | Fits -> Option.get !result
  | Different ->
      restore ();
      run r ctx handler []
  | Waits ->
      unsupported r.e r.token "catchTC of a computation that leaves constraints"

let start e ctx token =
  let unit_type = need e token "UNIT" in
  {
    e;
    token;
    kit = Quotation.kit e token ~outer:ctx.level;
    holes = Hashtbl.create 1;
    unit = (Core.datatype_info e.core unit_type).constructors.(0);
    operations =
      List.filter_map
        (fun operation ->
          Option.map (fun id -> (id, operation)) (builtin e operation))
        Pragmas.reflection_operations;
    pattern_lambda = lazy (need e token "AGDATERMEXTLAM");
    withheld = false;
  }

(* Agda's [unquoteTactic]: run [tactic] on [hole], a new metavariable of
   [type_] applied to the context, reflected as [meta x []]. *)
let run_on_hole r ctx tactic hole type_ =
  let e = r.e in
  let meta =
    match Core.spine_view [] hole with
    | Meta meta, _ -> meta
    | _ -> raise (Internal "a tactic's hole is a metavariable")
  in
  Hashtbl.replace r.holes meta (hole, type_, ctx.level);
  let reflected =
    App (App (Con r.kit.meta, Lit (Metavariable meta)), Con r.kit.nil)
  in
  try ignore (run r ctx (Core.apply e.core tactic (eval e ctx reflected)) [])
  with Failed message -> fail e r.token message

(* The tactic of an omitted argument. *)
let run_tactic e ctx token tactic hole type_ =
  run_on_hole (start e ctx token) ctx tactic hole type_

(* [unquote tactic] against [expected]: the tactic, of type [Term → TC ⊤], is
   run on a new hole of type [expected], which is the result. *)
let unquote e ctx token tactic expected =
  let tactic =
    Expression.check_tree e ctx tactic
      (eval e ctx (Quotation.tactic_type e token))
  in
  let r = start e ctx token in
  let hole = Metas.typed_meta e ctx token expected in
  run_on_hole r ctx (eval e ctx tactic) hole expected;
  hole
