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
        [ "kernel.agda"; "datatypes.agda"; "applied_modules.agda" ]);
  (* Change exactly one complete line. A moved proof keeps its check,
     while a renamed or duplicated clause must be reviewed. *)
  let rejects path ~before ~after ?(offset = 0) reason =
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
      | Some number -> number + offset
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
        "3 ≡ 3 !=< 3 ≡ 4")
