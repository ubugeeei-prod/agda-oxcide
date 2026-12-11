open Core
open Session

let pragma_words e token =
  let text = text e token in
  if String.length text < 6 || not (String.ends_with ~suffix:"#-}" text) then
    fail e token "malformed pragma";
  String.sub text 3 (String.length text - 6)
  |> String.map (function '\n' | '\r' | '\t' -> ' ' | c -> c)
  |> String.split_on_char ' '
  |> List.filter (fun word -> word <> "")

(* A function bound to an arithmetic builtin computes on literals by the
   kernel's own arithmetic. That agrees with its clauses only if they define
   the same function, so the binding is refused unless the function has the
   builtin's type and satisfies its defining equations on open terms. The
   equations cover every constructor form and recurse structurally, so they
   determine the function on all numerals. *)
let verify_builtin e token kind id =
  let core = e.core in
  let need name =
    match builtin e name with
    | Some id -> id
    | None -> fail e token ("this builtin needs the builtin " ^ name ^ " first")
  in
  let nat = need "NATURAL" in
  let zero = Core.eval core [] (Con (need "ZERO")) in
  let suc value =
    Core.apply core (Core.eval core [] (Con (need "SUC"))) value
  in
  let call id arguments =
    List.fold_left (Core.apply core) (Core.eval core [] (Def id)) arguments
  in
  let f left right = call id [ left; right ] in
  let m = VRigid (0, []) and n = VRigid (1, []) in
  (* The equations are built only once the type is known to fit: applying a
     function of another type to two arguments need not make sense. *)
  let check result equations =
    let type_ =
      Pi
        (Core.explicit "_", Def nat, Pi (Core.explicit "_", Def nat, Def result))
    in
    if
      not
        (Core.convertible core 0 (Core.global core id).type_value
           (Core.eval core [] type_))
    then fail e token "this function does not have the type of the builtin";
    List.iter
      (fun (left, right) ->
        if not (Core.convertible core 2 left right) then
          fail e token
            "this function does not satisfy the defining equations of the \
             builtin")
      (equations ())
  in
  let boolean name = Core.eval core [] (Con (need name)) in
  match kind with
  | Nat_plus ->
      check nat (fun () -> [ (f zero n, n); (f (suc m) n, suc (f m n)) ])
  | Nat_minus ->
      check nat (fun () ->
          [ (f n zero, n); (f zero (suc m), zero); (f (suc n) (suc m), f n m) ])
  | Nat_times ->
      let plus = need "NATPLUS" in
      check nat (fun () ->
          [ (f zero n, zero); (f (suc m) n, call plus [ n; f m n ]) ])
  | Nat_equal ->
      let true_ = boolean "TRUE" and false_ = boolean "FALSE" in
      check (need "BOOL") (fun () ->
          [
            (f zero zero, true_);
            (f zero (suc n), false_);
            (f (suc m) zero, false_);
            (f (suc m) (suc n), f m n);
          ])
  | Nat_less ->
      let true_ = boolean "TRUE" and false_ = boolean "FALSE" in
      check (need "BOOL") (fun () ->
          [
            (f zero zero, false_);
            (f (suc m) zero, false_);
            (f zero (suc n), true_);
            (f (suc m) (suc n), f m n);
          ])
  | Nat_div_helper | Nat_mod_helper ->
      (* On four literals the kernel divides instead of running the clauses. *)
      let k = VRigid (0, []) and m = VRigid (1, []) in
      let n = VRigid (2, []) and j = VRigid (3, []) in
      let g k m n j = call id [ k; m; n; j ] in
      let arrow codomain = Pi (Core.explicit "_", Def nat, codomain) in
      if
        not
          (Core.convertible core 0 (Core.global core id).type_value
             (Core.eval core [] (arrow (arrow (arrow (arrow (Def nat)))))))
      then fail e token "this function does not have the type of the builtin";
      let equations =
        if kind = Nat_div_helper then
          [
            (g k m zero j, k);
            (g k m (suc n) zero, g (suc k) m n m);
            (g k m (suc n) (suc j), g k m n j);
          ]
        else
          [
            (g k m zero j, k);
            (g k m (suc n) zero, g zero m n m);
            (g k m (suc n) (suc j), g (suc k) m n j);
          ]
      in
      List.iter
        (fun (left, right) ->
          if not (Core.convertible core 4 left right) then
            fail e token
              "this function does not satisfy the defining equations of the \
               builtin")
        equations

let primitive_identity e token name =
  let core = e.core in
  let equality, refl =
    match (builtin e "EQUALITY", builtin e "REFL") with
    | Some equality, Some refl -> (equality, refl)
    | _ -> fail e token (name ^ " needs the EQUALITY builtin")
  in
  let hidden name domain body =
    Pi ({ (explicit name) with visibility = Implicit }, domain, body)
  in
  let set index = Sort (Universe (Var index)) in
  let level = Def level_type in
  let equality_type =
    hidden "a" level
      (hidden "A" (set 0)
         (Pi (explicit "x", Var 0, Pi (explicit "y", Var 1, set 3))))
  in
  let refl_result =
    List.fold_left
      (fun fn arg -> App (fn, arg))
      (Def equality)
      [ Var 2; Var 1; Var 0; Var 0 ]
  in
  let refl_type =
    hidden "a" level (hidden "A" (set 0) (hidden "x" (Var 0) refl_result))
  in
  let has_type id expected =
    Core.convertible core 0 (Core.global core id).type_value
      (Core.eval core [] expected)
  in
  let info = Core.constructor_info core refl in
  if
    info.datatype <> equality || info.parameters <> 3 || info.fields <> 0
    || (not (has_type equality equality_type))
    || not (has_type refl refl_type)
  then fail e token (name ^ " needs the standard equality type");
  (equality, refl)

(* Primitive declarations install kernel operations only after checking their
   complete dependent types. *)
let strict_primitive e token name type_ =
  let core = e.core in
  let level = Def level_type in
  let set index = Sort (Universe (Var index)) in
  let hidden name domain body =
    Pi ({ (explicit name) with visibility = Implicit }, domain, body)
  in
  let explicit_pi name domain body = Pi (explicit name, domain, body) in
  let apply fn arguments =
    List.fold_left (fun fn argument -> App (fn, argument)) fn arguments
  in
  let has_type actual expected =
    Core.convertible core 0 actual (Core.eval core [] expected)
  in
  let dependent_function result =
    hidden "a" level
      (hidden "b" level
         (hidden "A" (set 1)
            (hidden "B"
               (explicit_pi "y" (Var 0) (set 2))
               (explicit_pi "x" (Var 1)
                  (explicit_pi "f"
                     (explicit_pi "y" (Var 2) (App (Var 2, Var 0)))
                     result)))))
  in
  let result = App (Var 2, Var 1) in
  let strict, expected =
    match name with
    | "primForce" -> (Force, dependent_function result)
    | "primForceLemma" ->
        let force =
          match Scope.find e.scope "primForce" with
          | Some
              {
                entity =
                  Global { id; prefix = 0; parameters = 0; reexported = false };
                _;
              }
            when (Core.global core id).definition = Primitive (Strict Force) ->
              Def id
          | _ -> fail e token "primForceLemma needs primForce in scope"
        in
        let equality, refl = primitive_identity e token name in
        let lhs = apply force [ Var 5; Var 4; Var 3; Var 2; Var 1; Var 0 ] in
        let rhs = App (Var 0, Var 1) in
        ( Force_lemma refl,
          dependent_function (apply (Def equality) [ Var 4; result; lhs; rhs ])
        )
    | _ -> unsupported e token ("primitive " ^ name)
  in
  if not (has_type type_ expected) then
    fail e token (name ^ " does not have the type of the primitive");
  Primitive (Strict strict)

let primitive e token name expected =
  let builtin_id name =
    match builtin e name with
    | Some id -> id
    | None -> fail e token ("primitive needs the " ^ name ^ " builtin")
  in
  let known name = Def (builtin_id name) in
  let bool () =
    ignore (builtin_id "TRUE");
    ignore (builtin_id "FALSE");
    known "BOOL"
  in
  let arrow domain codomain = Pi (Core.explicit "", domain, codomain) in
  let validate expected_type definition =
    if
      not
        (Core.convertible e.core 0 expected (Core.eval e.core [] expected_type))
    then fail e token (name ^ " does not have the type of the primitive");
    Primitive definition
  in
  let operation kind type_ = validate type_ (Text_operation kind) in
  let property property =
    operation (Char_property property) (arrow (known "CHAR") (bool ()))
  in
  let char_case kind =
    let char = known "CHAR" in
    operation kind (arrow char char)
  in
  let hidden name domain body =
    Pi ({ (Core.explicit name) with visibility = Implicit }, domain, body)
  in
  let level = Def Core.level_type in
  let set index = Sort (Universe (Var index)) in
  let quantify_item body = hidden "a" level (hidden "A" (set 0) body) in
  let has_type id type_ =
    Core.convertible e.core 0 (Core.global e.core id).type_value
      (Core.eval e.core [] type_)
  in
  let two_constructors name fields absent_type present_type =
    let data = builtin_id name in
    let info = Core.datatype_info e.core data in
    let malformed () =
      fail e token ("primitive needs the standard " ^ name ^ " shape")
    in
    match info.constructors with
    | [| first; second |]
      when info.parameters = 2 && info.indices = 0 && not info.record ->
        let absent, present =
          if (Core.constructor_info e.core first).fields = 0 then (first, second)
          else (second, first)
        in
        if
          (Core.constructor_info e.core present).fields <> fields
          || (not (has_type absent (quantify_item absent_type)))
          || not (has_type present (quantify_item present_type))
        then malformed ();
        (absent, present)
    | _ -> malformed ()
  in
  let char_list () =
    let list = known "LIST" in
    let at level element = App (App (list, level), element) in
    let nil, cons =
      two_constructors "LIST" 2 (at (Var 1) (Var 0))
        (arrow (Var 0) (arrow (at (Var 2) (Var 1)) (at (Var 3) (Var 2))))
    in
    ({ nil; cons }, at (Def Core.level_zero) (known "CHAR"))
  in
  let injective conversion =
    let label, conversion_key, operation, source, target =
      match conversion with
      | Word_to_nat_injective ->
          ( "Word64",
            "WORD64TONAT",
            Word_operation Word_to_nat,
            known "WORD64",
            known "NATURAL" )
      | Char_to_nat_injective ->
          ( "Char",
            "CHARTONAT",
            Text_operation Char_to_nat,
            known "CHAR",
            known "NATURAL" )
      | String_to_list_injective ->
          let constructors, chars = char_list () in
          ( "String-to-List",
            "STRINGTOLIST",
            Text_operation (String_to_list constructors),
            known "STRING",
            chars )
      | String_from_list_injective ->
          let constructors, chars = char_list () in
          ( "List-to-String",
            "STRINGFROMLIST",
            Text_operation (String_from_list constructors),
            chars,
            known "STRING" )
    in
    let conversion_id =
      match builtin e conversion_key with
      | Some id
        when (Core.global e.core id).definition = Primitive operation
             && has_type id (arrow source target) ->
          id
      | _ -> fail e token (name ^ " needs the checked " ^ label ^ " conversion")
    in
    let equality, refl = primitive_identity e token name in
    let eq carrier left right =
      let apply argument function_ = App (function_, argument) in
      Def equality
      |> apply (Def Core.level_zero)
      |> apply carrier |> apply left |> apply right
    in
    let convert index = App (Def conversion_id, Var index) in
    let evidence = eq target (convert 1) (convert 0) in
    let result = eq source (Var 2) (Var 1) in
    validate
      (arrow source (arrow source (arrow evidence result)))
      (Conversion_injective (conversion, refl))
  in
  let uncons_type () =
    let sigma = builtin_id "SIGMA" in
    let info = Core.datatype_info e.core sigma in
    let product a b item family =
      App (App (App (App (Def sigma, a), b), item), family)
    in
    let constructor_type =
      hidden "a" level
        (hidden "b" level
           (hidden "A" (set 1)
              (hidden "B"
                 (arrow (Var 0) (set 2))
                 (arrow (Var 1)
                    (arrow
                       (App (Var 1, Var 0))
                       (product (Var 5) (Var 4) (Var 3) (Var 2)))))))
    in
    let pair =
      match info.constructors with
      | [| pair |]
        when info.record && info.parameters = 4 && info.indices = 0
             && (Core.constructor_info e.core pair).fields = 2
             && has_type pair constructor_type ->
          pair
      | _ -> fail e token "primitive needs the standard SIGMA shape"
    in
    let maybe = known "MAYBE" in
    let at level item = App (App (maybe, level), item) in
    let nothing, just =
      two_constructors "MAYBE" 1 (at (Var 1) (Var 0))
        (arrow (Var 0) (at (Var 2) (Var 1)))
    in
    let zero = Def Core.level_zero and string = known "STRING" in
    let payload =
      product zero zero (known "CHAR") (Lam (Core.explicit "", string))
    in
    ({ nothing; just; pair }, arrow string (at zero payload))
  in
  match name with
  | "primCharType" | "primStringType" ->
      validate (Sort (Universe (Def Core.level_zero)))
        (Text_type
           (if name = "primCharType" then Character_type else String_type))
  | "primWord64Type" ->
      validate (Sort (Universe (Def Core.level_zero))) Word_type
  | "primWord64ToNat" ->
      validate
        (arrow (known "WORD64") (known "NATURAL"))
        (Word_operation Word_to_nat)
  | "primWord64FromNat" ->
      validate
        (arrow (known "NATURAL") (known "WORD64"))
        (Word_operation Word_from_nat)
  | "primWord64ToNatInjective" -> injective Word_to_nat_injective
  | "primCharToNat" ->
      operation Char_to_nat (arrow (known "CHAR") (known "NATURAL"))
  | "primCharToNatInjective" -> injective Char_to_nat_injective
  | "primNatToChar" ->
      operation Nat_to_char (arrow (known "NATURAL") (known "CHAR"))
  | "primCharEquality" ->
      let char = known "CHAR" in
      operation Char_equal (arrow char (arrow char (bool ())))
  | "primIsLower" -> property Lower
  | "primIsDigit" -> property Digit
  | "primIsAlpha" -> property Alpha
  | "primIsSpace" -> property Space
  | "primIsAscii" -> property Ascii
  | "primIsLatin1" -> property Latin1
  | "primIsPrint" -> property Print
  | "primIsHexDigit" -> property Hex_digit
  | "primToUpper" -> char_case Char_upper
  | "primToLower" -> char_case Char_lower
  | "primShowChar" ->
      operation Show_char (arrow (known "CHAR") (known "STRING"))
  | "primShowString" ->
      let string = known "STRING" in
      operation Show_string (arrow string string)
  | "primStringToList" ->
      let constructors, chars = char_list () in
      operation (String_to_list constructors) (arrow (known "STRING") chars)
  | "primStringToListInjective" -> injective String_to_list_injective
  | "primStringFromList" ->
      let constructors, chars = char_list () in
      operation (String_from_list constructors) (arrow chars (known "STRING"))
  | "primStringFromListInjective" -> injective String_from_list_injective
  | "primStringUncons" ->
      let constructors, type_ = uncons_type () in
      operation (String_uncons constructors) type_
  | "primStringAppend" ->
      let string = known "STRING" in
      operation String_append (arrow string (arrow string string))
  | "primStringEquality" ->
      let string = known "STRING" in
      operation String_equal (arrow string (arrow string (bool ())))
  | "primShowNat" ->
      operation Show_nat (arrow (known "NATURAL") (known "STRING"))
  | "primShowInteger" ->
      let positive = builtin_id "INTEGERPOS" in
      let negative = builtin_id "INTEGERNEGSUC" in
      operation
        (Show_int { positive; negative })
        (arrow (known "INTEGER") (known "STRING"))
  | _ -> strict_primitive e token name expected

let pragma e token =
  match pragma_words e token with
  | "OPTIONS" :: options ->
      List.iter
        (function
          | "--safe" -> e.safe <- true
          | "--without-K" | "--cubical-compatible" -> e.without_k <- true
          | "--with-K" -> e.without_k <- false
          | "--postfix-projections" -> e.projections <- Postfix
          | "--no-postfix-projections" -> e.projections <- Prefix
          (* These forbid features that are not implemented anyway. *)
          | "--no-sized-types" | "--no-guardedness" | "--exact-split"
          (* These enable features. Their constructs are separate errors
             until they are implemented, so the flag itself is harmless. *)
          | "--guardedness" | "--sized-types" ->
              ()
          (* Silencing a warning accepts nothing new; turning warnings into
             errors would need the warnings themselves. *)
          | option
            when String.starts_with ~prefix:"--warning=no" option
                 || String.starts_with ~prefix:"-Wno" option ->
              ()
          | option -> unsupported e token ("option " ^ option))
        options
  | [ "BUILTIN"; builtin; name ] -> (
      let core = e.core in
      let bind name id = happened e (Interface.Bound (name, id)) in
      let function_ kind =
        match Scope.find e.scope name with
        | Some { entity = Global { id; _ }; _ } -> (
            match (Core.global core id).definition with
            | Function fn ->
                verify_builtin e token kind id;
                fn.builtin <- Some kind;
                bind builtin id
            | _ -> fail e token "this builtin must be a defined function")
        | _ -> fail e token ("not in scope: " ^ name)
      in
      let constructor () =
        match Scope.find e.scope name with
        | Some { entity = Constructors [ id ]; _ } -> id
        | _ -> fail e token ("expected a constructor: " ^ name)
      in
      let datatype () =
        match Scope.find e.scope name with
        | Some { entity = Global { id; _ }; _ } when datatype_of e id <> None ->
            (id, Option.get (datatype_of e id))
        | _ -> fail e token ("expected a datatype: " ^ name)
      in
      match builtin with
      | "FROMNAT" | "FROMNEG" | "FROMSTRING" -> (
          match Scope.find e.scope name with
          | Some { entity = Global { id; prefix = 0; parameters = 0; _ }; _ } ->
              let kind =
                match builtin with
                | "FROMNAT" -> Interface.From_nat
                | "FROMNEG" -> Interface.From_neg
                | _ -> Interface.From_string
              in
              note_literal_name e id name;
              happened e (Interface.Literal_converter (kind, id))
          | Some { entity = Global _; _ } ->
              unsupported e token "a literal converter with module parameters"
          | _ -> fail e token ("expected a defined name: " ^ name))
      | "NATURAL" -> (
          let id, info = datatype () in
          match info.constructors with
          | [| first; second |] ->
              let zero, suc =
                if (constructor_of e first).fields = 0 then (first, second)
                else (second, first)
              in
              if
                (constructor_of e zero).fields <> 0
                || (constructor_of e suc).fields <> 1
                || info.parameters <> 0 || info.indices <> 0
                || not
                     (Core.convertible core 0 (Core.global core suc).type_value
                        (Core.eval core []
                           (Pi (Core.explicit "_", Def id, Def id))))
              then fail e token "NATURAL needs zero and successor constructors";
              bind "NATURAL" id;
              bind "ZERO" zero;
              bind "SUC" suc;
              Core.bind_naturals core ~zero ~suc;
              happened e (Interface.Naturals { zero; suc })
          | _ -> fail e token "NATURAL needs exactly two constructors")
      | "NATPLUS" -> function_ Nat_plus
      | "NATMINUS" -> function_ Nat_minus
      | "NATTIMES" -> function_ Nat_times
      | "NATEQUALS" -> function_ Nat_equal
      | "NATLESS" -> function_ Nat_less
      | "NATDIVSUCAUX" -> function_ Nat_div_helper
      | "NATMODSUCAUX" -> function_ Nat_mod_helper
      | "INTEGER" ->
          let id, info = datatype () in
          let nat =
            match Session.builtin e "NATURAL" with
            | Some nat -> nat
            | None -> fail e token "INTEGER needs the NATURAL builtin"
          in
          let type_ =
            Core.eval core [] (Pi (Core.explicit "", Def nat, Def id))
          in
          if
            info.parameters <> 0 || info.indices <> 0 || info.record
            || Array.length info.constructors <> 2
            || not
                 (Array.for_all
                    (fun constructor ->
                      (constructor_of e constructor).fields = 1
                      && Core.convertible core 0
                           (Core.global core constructor).type_value type_)
                    info.constructors)
          then fail e token "INTEGER needs two constructors from NATURAL";
          bind builtin id
      | "INTEGERPOS" | "INTEGERNEGSUC" ->
          let id = constructor () in
          (match Session.builtin e "INTEGER" with
          | Some integer when (constructor_of e id).datatype = integer -> ()
          | _ -> fail e token (builtin ^ " needs a constructor of INTEGER"));
          let other =
            if builtin = "INTEGERPOS" then "INTEGERNEGSUC" else "INTEGERPOS"
          in
          if Session.builtin e other = Some id then
            fail e token
              "INTEGERPOS and INTEGERNEGSUC need different constructors";
          bind builtin id
      | "CHAR" | "STRING" | "WORD64" -> (
          let primitive =
            if builtin = "WORD64" then Word_type
            else
              Text_type
                (if builtin = "CHAR" then Character_type else String_type)
          in
          match Scope.find e.scope name with
          | Some { entity = Global { id; _ }; _ } -> (
              match Core.force core (Core.eval core [] (Def id)) with
              | VDef (id, [])
                when (Core.global core id).definition = Primitive primitive ->
                  bind builtin id
              | _ -> fail e token (builtin ^ " needs its primitive type"))
          | _ -> fail e token ("expected a type: " ^ name))
      | "BOOL" | "LIST" | "MAYBE" | "UNIT" | "SIGMA" | "EQUALITY" ->
          let id, info = datatype () in
          if
            builtin = "BOOL"
            && not
                 (info.parameters = 0 && info.indices = 0
                 && Array.length info.constructors = 2
                 && Array.for_all
                      (fun constructor ->
                        (constructor_of e constructor).fields = 0)
                      info.constructors)
          then fail e token "BOOL needs exactly two constant constructors";
          bind builtin id;
          if builtin = "EQUALITY" then (
            if Array.length info.constructors <> 1 || info.indices <> 1 then
              fail e token "EQUALITY needs one constructor and one index";
            bind "REFL" info.constructors.(0))
      | "TRUE" | "FALSE" ->
          let id = constructor () in
          let other = if builtin = "TRUE" then "FALSE" else "TRUE" in
          (match Session.builtin e "BOOL" with
          | Some bool when (constructor_of e id).datatype = bool -> ()
          | _ -> fail e token (builtin ^ " needs a constructor of BOOL"));
          if Session.builtin e other = Some id then
            fail e token "TRUE and FALSE need different constructors";
          bind builtin id;
          let value = builtin = "TRUE" in
          Core.bind_boolean core ~value id;
          happened e (Interface.Boolean { value; constructor = id })
      | _ -> unsupported e token ("builtin " ^ builtin))
  | [ "INLINE"; name ] -> (
      (* Inlining changes no reduction, only what the termination checker
         sees of a call. *)
      match Scope.find e.scope name with
      | Some { entity = Global { id; _ }; _ } -> (
          match (Core.global e.core id).definition with
          | Function _ -> Hashtbl.replace e.session.inline id ()
          | _ -> ())
      | _ -> ())
  | ( "INLINE" | "NOINLINE" | "COMPILE" | "FOREIGN" | "DISPLAY" | "STATIC"
    | "WARNING_ON_USAGE" | "WARNING_ON_IMPORT" )
    :: _ ->
      ()
  | word :: _ -> unsupported e token ("pragma " ^ word)
  | [] -> fail e token "empty pragma"
