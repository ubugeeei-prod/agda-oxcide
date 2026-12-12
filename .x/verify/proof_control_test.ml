let describe, assert_eq = Test.(describe, assert_eq)

let () =
  describe "proof control" @@ fun it ->
  let case before =
    List.find
      (fun (case : Proof_control.t) -> case.before = before)
      Proof_control.cases
  in
  it "should replace a complete clause and preserve surrounding lines"
    (fun () ->
      let edit = case "sound Γ (var i) A p = ⊢var p" in
      let wrap line = "-- " ^ edit.before ^ "\n" ^ line ^ "\n\n" in
      assert_eq
        ~expected:(Ok (wrap edit.after, 2))
        (Proof_control.apply edit (wrap edit.before)));
  it "should refuse absent or ambiguous clauses" (fun () ->
      let edit = case "sound Γ (var i) A p = ⊢var p" in
      assert_eq
        ~expected:(Error ("missing " ^ edit.before))
        (Proof_control.apply edit "");
      assert_eq
        ~expected:(Error ("repeated " ^ edit.before))
        (Proof_control.apply edit (edit.before ^ "\n" ^ edit.before)));
  it "should locate the affected theorem after inserting a line" (fun () ->
      let edit = case "  constructor _,_" in
      let clause = "η p = refl" in
      let wrap line = line ^ "\n\n" ^ clause in
      assert_eq
        ~expected:(Ok (wrap edit.after, 4))
        (Proof_control.apply edit (wrap edit.before));
      assert_eq
        ~expected:(Error ("missing " ^ clause))
        (Proof_control.apply edit edit.before);
      assert_eq
        ~expected:(Error ("repeated " ^ clause))
        (Proof_control.apply edit (clause ^ "\n" ^ wrap edit.before)))
