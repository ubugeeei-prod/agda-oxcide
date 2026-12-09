open Test_support

let entry ?(fixity = Mixfix.default_fixity) entity = { Scope.entity; fixity }
let fixity associativity level = { Mixfix.associativity; level }

let later_bindings_shadow_earlier_ones () =
  let scope = Scope.add (Scope.empty ()) "x" (entry 1) in
  let scope = Scope.add scope "y" (entry 2) in
  let scope = Scope.add scope "x" (entry 3) in
  (match Scope.find scope "x" with
  | Some { entity = 3; _ } -> ()
  | _ -> fail "a later binding did not shadow");
  (match Scope.find scope "y" with
  | Some { entity = 2; _ } -> ()
  | _ -> fail "an unrelated binding changed");
  require (Scope.find scope "z" = None) "an unbound name resolved";
  require
    (Scope.find (Scope.empty ()) "x" = None)
    "the empty scope binds a name"

let scopes_are_persistent () =
  let before = Scope.add (Scope.empty ()) "x" (entry 1) in
  let after = Scope.add before "x" (entry 2) in
  let removed = Scope.remove after "x" in
  (match (Scope.find before "x", Scope.find after "x") with
  | Some { entity = 1; _ }, Some { entity = 2; _ } -> ()
  | _ -> fail "an update changed an earlier scope");
  require (Scope.find removed "x" = None) "a removed name still resolves";
  require (Scope.find after "x" <> None) "removal changed an earlier scope"

let modules_nest_without_replacing_siblings () =
  let inner = Scope.add (Scope.empty ()) "y" (entry 3) in
  let scope = Scope.add_module (Scope.empty ()) [ "A"; "B" ] inner in
  let scope = Scope.add_module scope [ "A"; "C" ] (Scope.empty ()) in
  (match Scope.find_module scope [ "A"; "B" ] with
  | Some found ->
      require (Scope.find found "y" <> None) "nested name is missing"
  | None -> fail "a sibling module replaced its neighbour");
  require
    (Scope.find_module scope [ "A"; "C" ] <> None)
    "the sibling is missing";
  require
    (Scope.find_module scope [ "A"; "D" ] = None)
    "an unknown module resolved";
  require (Scope.find_module scope [ "B" ] = None) "a nested module leaked";
  (match Scope.find_module scope [] with
  | Some same ->
      require (same == scope) "the empty path is not the scope itself"
  | None -> fail "the empty path did not resolve");
  let rebound = Scope.add_module scope [ "A"; "B" ] (Scope.empty ()) in
  match Scope.find_module rebound [ "A"; "B" ] with
  | Some found ->
      require (Scope.find found "y" = None) "rebinding kept old names"
  | None -> fail "the rebound module is missing"

let entities_map_through_nested_modules () =
  let inner = Scope.add (Scope.empty ()) "y" (entry 3) in
  let scope =
    Scope.add (Scope.add_module (Scope.empty ()) [ "M" ] inner) "x" (entry 2)
  in
  let doubled = Scope.map scope (fun value -> value * 2) in
  (match Scope.find doubled "x" with
  | Some { entity = 4; _ } -> ()
  | _ -> fail "mapping did not reach a name");
  (match Scope.find_module doubled [ "M" ] with
  | Some inner -> (
      match Scope.find inner "y" with
      | Some { entity = 6; _ } -> ()
      | _ -> fail "mapping did not reach a nested module")
  | None -> fail "mapping lost a module");
  equal_int ~expected:2
    (Scope.fold_names scope 0 (fun _ (entry : int Scope.entry) sum ->
         sum + entry.entity));
  equal_int ~expected:1
    (Scope.fold_modules scope 0 (fun _ _ count -> count + 1))

let operator_parts_follow_the_bindings () =
  let scope =
    Scope.add (Scope.empty ()) "_+_" (entry ~fixity:(fixity Mixfix.Left 6.0) 1)
  in
  let scope = Scope.add scope "if_then_else_" (entry 2) in
  (match Scope.notations scope "+" with
  | [ notation ] ->
      equal_string ~expected:"_+_" notation.name;
      require (notation.fixity.level = 6.0) "the fixity was not kept"
  | _ -> fail "an infix part did not find its operator");
  equal_int ~expected:1 (List.length (Scope.notations scope "then"));
  require
    (Scope.notations scope "plain" = [])
    "an unknown part found an operator";
  (* The index may be stale; lookups confirm against the bindings. *)
  let removed = Scope.remove scope "_+_" in
  require (Scope.notations removed "+" = []) "a removed operator still parses";
  let rebound =
    Scope.add scope "_+_" (entry ~fixity:(fixity Mixfix.Right 2.0) 3)
  in
  match Scope.notations rebound "+" with
  | [ notation ] ->
      require (notation.fixity.level = 2.0) "a stale fixity was used"
  | _ -> fail "rebinding duplicated the operator"

let resolution_uses_the_scope's_notations () =
  let scope =
    Scope.add (Scope.empty ()) "_+_" (entry ~fixity:(fixity Mixfix.Left 6.0) 1)
  in
  let scope =
    Scope.add scope "_*_" (entry ~fixity:(fixity Mixfix.Left 7.0) 2)
  in
  let token word =
    match Scope.notations scope word with
    | [] -> Mixfix.Atom word
    | notations -> Mixfix.Part (word, word, notations)
  in
  match Mixfix.resolve (Array.map token [| "a"; "+"; "b"; "*"; "c" |]) with
  | Ok
      (Mixfix.Operator
        ( "_+_",
          _,
          [
            Mixfix.Leaf "a";
            Mixfix.Operator ("_*_", _, [ Mixfix.Leaf "b"; Mixfix.Leaf "c" ]);
          ] )) ->
      ()
  | _ -> fail "fixities from the scope did not decide the grouping"

let shared_names_merge_their_fixities () =
  let fixity associativity level = { Mixfix.associativity; level } in
  let left5 = fixity Mixfix.Left 5.0 and right5 = fixity Mixfix.Right 5.0 in
  let right4 = fixity Mixfix.Right 4.0 in
  let none = Mixfix.default_fixity in
  (* A declaration without a fixity says nothing. *)
  require (Scope.merge_fixity none right5 = right5) "undeclared on the left";
  require (Scope.merge_fixity right5 none = right5) "undeclared on the right";
  require (Scope.merge_fixity none none = none) "both undeclared";
  require (Scope.merge_fixity right5 right5 = right5) "the same fixity twice";
  (* One level with two associativities keeps the level only. *)
  require
    (Scope.merge_fixity left5 right5 = fixity Mixfix.Non 5.0)
    "disagreeing associativities";
  require
    (Scope.merge_fixity right5 left5 = fixity Mixfix.Non 5.0)
    "the other order";
  (* Two levels leave nothing usable, and nothing repairs that. *)
  let broken = Scope.merge_fixity right4 right5 in
  require (Scope.is_conflicting broken) "two levels";
  require (not (Scope.is_conflicting right5)) "one level";
  require
    (Scope.is_conflicting (Scope.merge_fixity broken none))
    "then undeclared";
  require
    (Scope.is_conflicting (Scope.merge_fixity right5 broken))
    "then declared"

let () =
  run "scope"
    [
      case "shared names merge their fixities" shared_names_merge_their_fixities;
      case "later bindings shadow earlier ones"
        later_bindings_shadow_earlier_ones;
      case "scopes are persistent" scopes_are_persistent;
      case "modules nest without replacing siblings"
        modules_nest_without_replacing_siblings;
      case "entities map through nested modules"
        entities_map_through_nested_modules;
      case "operator parts follow the bindings"
        operator_parts_follow_the_bindings;
      case "resolution uses the scope's notations"
        resolution_uses_the_scope's_notations;
    ]
