let () =
  Test.describe "successor-indexed vector projection" @@ fun it ->
  let body =
    {|module vector where
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
data Vec (A : Set) : Nat → Set where
  nil : Vec A zero
  cons : {n : Nat} → A → Vec A n → Vec A (suc n)
|}
  in
  let checked definition =
    match
      Check.run ~path:"vector.agda" (Source.of_string (body ^ definition))
    with
    | Ok checked -> checked
    | Error d -> Test.fail d.message
  in
  it "should eliminate the empty arm and keep precisely the selected head"
    (fun () ->
      let checked =
        checked
          "main : {n : Nat} → Bool → Vec Nat (suc n) → Nat\n\
           main false _ = zero\n\
           main true (cons x _) = x\n"
      in
      let entry = Check.Hir.global_count checked - 1 in
      let session = Jit.session checked in
      let prepare values =
        let vector = Option.get (Jit.nonempty_vector values) in
        Test.assert_eq ~expected:(Ok (Jit.Constant (Nat 0)))
          (Jit.specialize ~vector checked ~entry ~argument:(Some false));
        Result.get_ok (Jit.prepare ~vector session ~entry)
      in
      let first = prepare [: 7; 8 :] in
      Test.require
        (prepare [: 7 :] == first)
        "unused tail changed specialization";
      let edited = prepare [: 42 :] in
      Test.assert_eq ~expected:(Jit.Nat 7) (Jit.call first true);
      Test.assert_eq ~expected:(Jit.Nat 42) (Jit.call edited true);
      Test.assert_eq ~expected:(Jit.Nat 0) (Jit.call edited false));
  it "should reject empty inputs, negative elements and an unconstrained index"
    (fun () ->
      Test.assert_eq ~expected:None (Jit.nonempty_vector [::]);
      Test.assert_eq ~expected:None (Jit.nonempty_vector [: 2; -1 :]);
      let checked =
        checked
          "main : {n : Nat} → Bool → Vec Nat n → Nat\n\
           main b nil = 0\n\
           main b (cons x _) = x\n"
      in
      let vector = Option.get (Jit.nonempty_vector [: 7 :]) in
      let entry = Check.Hir.global_count checked - 1 in
      Test.require
        (Result.is_error (Jit.prepare ~vector (Jit.session checked) ~entry))
        "a possibly empty vector was admitted as successor-indexed")
