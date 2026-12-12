let describe, failf, contains = Test.(describe, failf, contains)

let () =
  describe "proof controls" @@ fun it ->
  let read path = In_channel.with_open_bin path In_channel.input_all in
  let check path text inspect =
    let syntax = Parse.parse (Lex.scan (Source.of_string text)) in
    List.iter
      (fun (name, eval_mode) ->
        inspect name (Check.from_syntax ~eval_mode ~safe:true ~path syntax))
      Core.
        [
          ("reference", Reference);
          ("cached", Cached);
          ("native", Native);
          ("projection", Projection);
        ]
  in
  it "should check the unchanged specifications with every evaluator" (fun () ->
      List.iter
        (fun path ->
          check path (read path) (fun mode -> function
            | Ok _ -> ()
            | Error d -> failf "%s %s:%d: %s" mode path d.line d.message))
        [
          "kernel.agda";
          "datatypes.agda";
          "context.agda";
          "patterns.agda";
          "records.agda";
          "applied_modules.agda";
        ]);
  (* Change exactly one complete line. A moved proof keeps its check,
     while a renamed or duplicated clause must be reviewed. *)
  let rejects path ~before ~after ?(offset = 0) ?reported reason =
    let changed = ref None in
    let text =
      read path |> String.split_on_char '\n'
      |> List.mapi (fun index line ->
             if line <> before then line
             else (
               if Option.is_some !changed then
                 failf "%s: repeated %s" path before;
               changed := Some (index + 1);
               after))
      |> String.concat "\n"
    in
    let line =
      match !changed with
      | Some number -> (
          match reported with
          | None -> number + offset
          | Some clause -> (
              match
                List.find_index (String.equal clause)
                  (String.split_on_char '\n' text)
              with
              | Some index -> index + 1
              | None -> failf "%s: missing diagnostic site %s" path clause))
      | None -> failf "%s: missing %s" path before
    in
    check path text (fun mode -> function
      | Ok _ -> failf "%s %s accepted %s" mode path after
      | Error { kind = Check.Typing; file = None; line = at; message; _ }
        when at = line && contains message reason ->
          ()
      | Error d ->
          failf "%s expected %s:%d: %s, got line %d: %s" mode path line reason
            d.line d.message)
  in
  it "should require the lookup evidence in the variable rule" (fun () ->
      rejects "kernel.agda" ~before:"sound Γ (var i) A p = ⊢var p"
        ~after:"sound Γ (var i) A p = ⊢var refl" "!=< just");
  it "should reject a hole in the soundness derivation" (fun () ->
      rejects "kernel.agda" ~before:"sound Γ (var i) A p = ⊢var p"
        ~after:"sound Γ (var i) A p = ?" "unsolved goal");
  it "should require the variable case of soundness" (fun () ->
      rejects "kernel.agda" ~before:"sound Γ (var i) A p = ⊢var p" ~after:""
        ~offset:1 "no clause covers (Γ) (var _)");
  it "should use the argument evidence for the application premise" (fun () ->
      rejects "kernel.agda"
        ~before:"  ⊢app (sound Γ t (A ⇒ B) function) (sound Γ u A argument)"
        ~after:"  ⊢app (sound Γ t (A ⇒ B) function) (sound Γ u A function)"
        "!=< infer");
  it "should reject exchanging the domain and codomain of application"
    (fun () ->
      rejects "kernel.agda"
        ~before:"apply-sound : ∀ F A B → apply F A ≡ just B → F ≡ A ⇒ B"
        ~after:"apply-sound : ∀ F A B → apply F A ≡ just B → F ≡ B ⇒ A"
        ~offset:2 "!=<");
  it "should require the right identity rewrite for the maximum" (fun () ->
      rejects "datatypes.agda"
        ~before:"⊔-fits (suc m) zero (suc d) rewrite ∧-true (m ≤ᵇ d) = refl"
        ~after:"⊔-fits (suc m) zero (suc d) = refl" "∧ true");
  it "should reject a recursive call on the original bounded value" (fun () ->
      rejects "datatypes.agda" ~before:"value (next i) = suc (value i)"
        ~after:"value (next i) = suc (value (next i))" ~offset:(-1)
        "termination checking failed for value");
  it "should reject moving a bounded field to the left of an arrow" (fun () ->
      rejects "datatypes.agda" ~before:"  next : Bounded n → Bounded (suc n)"
        ~after:"  next : (Bounded n → ℕ) → Bounded (suc n)"
        "Bounded is not strictly positive");
  it "should distinguish applications at different module arguments" (fun () ->
      rejects "applied_modules.agda"
        ~before:"applied-twice : N.twice ≡ M.twice ℕ 3"
        ~after:"applied-twice : N.twice ≡ M.twice ℕ 4" ~offset:1
        "3 ≡ 3 !=< 3 ≡ 4");
  it "should require the refined slot to hold the new value" (fun () ->
      rejects "context.agda" ~before:"(x ∷ xs) [ zero ≔ v ] = v ∷ xs"
        ~after:"(x ∷ xs) [ zero ≔ v ] = x ∷ xs"
        ~reported:"defined (x ∷ Γ) zero v y p = refl" "!=< just x ≡ just v");
  it "should distinguish the old lookup from the refined lookup" (fun () ->
      rejects "context.agda" ~before:"defined (x ∷ Γ) zero v y p = refl"
        ~after:"defined (x ∷ Γ) zero v y p = p" "!=< just v ≡ just v");
  it "should require induction when inserting a hidden wildcard" (fun () ->
      rejects "patterns.agda"
        ~before:"  rewrite align-size fs [] qs rest = refl" ~after:"  = refl"
        "size Visibility");
  it "should handle extra patterns after all fields are consumed" (fun () ->
      rejects "patterns.agda" ~before:"align [] (_ ∷ _) = nothing" ~after:""
        ~offset:(-1) "no clause covers ([])");
  it "should give an explicit record field precedence over an opened module"
    (fun () ->
      rejects "records.agda"
        ~before:"  from-explicit-field : Package.item overridden ≡ 7"
        ~after:"  from-explicit-field : Package.item overridden ≡ 4" ~offset:1
        "7 ≡ 7 !=< 7 ≡ 4");
  it "should respect the associativity declared in a record" (fun () ->
      rejects "records.agda" ~before:"  infixl 5 _∘_" ~after:"  infixr 5 _∘_"
        ~reported:
          "left-composition = record { _∘_ = _+_ ; law = λ a b c → refl }"
        "((a + b) + c)");
  it "should require eta for dependent pair reconstruction" (fun () ->
      rejects "records.agda" ~before:"  constructor _,_"
        ~after:"  no-eta-equality\n  constructor _,_" ~reported:"η p = refl"
        "!=< (p .fst , p .snd) ≡ p")
