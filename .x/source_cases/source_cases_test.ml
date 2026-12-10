let describe, require, equal_int = Test.(describe, require, equal_int)
let raises = Test.raises

let () =
  describe "source_cases" @@ fun it ->
  it "should ensure that accepted sources pass and report their definitions"
    (fun () ->
      Source_cases.accepts "two : ℕ\ntwo = 2\n";
      (* The prelude's empty type counts as a definition of the case. *)
      equal_int ~expected:2 (Source_cases.definitions "two : ℕ\ntwo = 2\n");
      equal_int ~expected:1 (Source_cases.definitions "");
      equal_int ~expected:1
        (Source_cases.definitions ~bare:true "U : Set₁\nU = Set\n");
      Source_cases.accepts ~bare:true "U : Set₁\nU = Set\n");
  it "should ensure that a rejection must be for the stated reason" (fun () ->
      Source_cases.rejects "bad : ℕ\nbad = true\n" "!=<";
      raises ~expected:"a different reason"
        ~matches:(function Test.Assertion_failed _ -> true | _ -> false)
        (fun () -> Source_cases.rejects "bad : ℕ\nbad = true\n" "termination");
      raises ~expected:"an accepted source"
        ~matches:(function Test.Assertion_failed _ -> true | _ -> false)
        (fun () -> Source_cases.rejects "two : ℕ\ntwo = 2\n" "!=<");
      raises ~expected:"a rejected source"
        ~matches:(function Test.Assertion_failed _ -> true | _ -> false)
        (fun () -> Source_cases.accepts "bad : ℕ\nbad = true\n"));
  it "should ensure that options and modules reach the checker" (fun () ->
      Source_cases.rejects ~options:"{-# OPTIONS --safe #-}\n"
        "postulate\n  A : Set\n" "--safe";
      Source_cases.accepts
        ~modules:[ ("Lib", "module Lib where\nU : Set₁\nU = Set\n") ]
        "open import Lib\nV : U\nV = ℕ\n";
      Source_cases.rejects "open import Lib\n" "module not found";
      (* The prelude is absent from a bare source. *)
      Source_cases.rejects ~bare:true "two : ℕ\ntwo = 2\n" "not in scope");
  it "should ensure that fragments are found anywhere" (fun () ->
      require (Source_cases.contains "abcde" "cd") "an inner fragment";
      require (Source_cases.contains "abcde" "") "the empty fragment";
      require (Source_cases.contains "abcde" "abcde") "the whole text";
      require
        (not (Source_cases.contains "abcde" "ce"))
        "a non-contiguous fragment";
      require (not (Source_cases.contains "ab" "abc")) "a longer fragment")
