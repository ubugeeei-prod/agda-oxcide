open Test_support

let accepted_sources_pass_and_report_their_definitions () =
  Source_cases.accepts "two : ℕ\ntwo = 2\n";
  (* The prelude's empty type counts as a definition of the case. *)
  equal_int ~expected:2 (Source_cases.definitions "two : ℕ\ntwo = 2\n");
  equal_int ~expected:1 (Source_cases.definitions "");
  equal_int ~expected:1
    (Source_cases.definitions ~bare:true "U : Set₁\nU = Set\n");
  Source_cases.accepts ~bare:true "U : Set₁\nU = Set\n"

let a_rejection_must_be_for_the_stated_reason () =
  Source_cases.rejects "bad : ℕ\nbad = true\n" "!=<";
  raises ~expected:"a different reason"
    ~matches:(function Assertion_failed _ -> true | _ -> false)
    (fun () -> Source_cases.rejects "bad : ℕ\nbad = true\n" "termination");
  raises ~expected:"an accepted source"
    ~matches:(function Assertion_failed _ -> true | _ -> false)
    (fun () -> Source_cases.rejects "two : ℕ\ntwo = 2\n" "!=<");
  raises ~expected:"a rejected source"
    ~matches:(function Assertion_failed _ -> true | _ -> false)
    (fun () -> Source_cases.accepts "bad : ℕ\nbad = true\n")

let options_and_modules_reach_the_checker () =
  Source_cases.rejects ~options:"{-# OPTIONS --safe #-}\n"
    "postulate\n  A : Set\n" "--safe";
  Source_cases.accepts
    ~modules:[ ("Lib", "module Lib where\nU : Set₁\nU = Set\n") ]
    "open import Lib\nV : U\nV = ℕ\n";
  Source_cases.rejects "open import Lib\n" "module not found";
  (* The prelude is absent from a bare source. *)
  Source_cases.rejects ~bare:true "two : ℕ\ntwo = 2\n" "not in scope"

let fragments_are_found_anywhere () =
  require (Source_cases.contains "abcde" "cd") "an inner fragment";
  require (Source_cases.contains "abcde" "") "the empty fragment";
  require (Source_cases.contains "abcde" "abcde") "the whole text";
  require (not (Source_cases.contains "abcde" "ce")) "a non-contiguous fragment";
  require (not (Source_cases.contains "ab" "abc")) "a longer fragment"

let () =
  describe "source_cases"
    [
      it "should ensure that accepted sources pass and report their definitions"
        accepted_sources_pass_and_report_their_definitions;
      it "should ensure that a rejection must be for the stated reason"
        a_rejection_must_be_for_the_stated_reason;
      it "should ensure that options and modules reach the checker"
        options_and_modules_reach_the_checker;
      it "should ensure that fragments are found anywhere"
        fragments_are_found_anywhere;
    ]
