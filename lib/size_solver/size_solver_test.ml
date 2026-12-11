let describe, assert_eq, require = Test.(describe, assert_eq, require)

open Size_solver

let () =
  describe "size_solver" @@ fun it ->
  let le left right = { left; cmp = Le; right } in
  let lt left right = { left; cmp = Lt; right } in
  let i = Rigid (0, 0) and j = Rigid (1, 0) in
  it "should solve a metavariable to its least lower bound" (fun () ->
      (* i ≤ X, X ≤ ↑ i *)
      assert_eq
        ~expected:(Ok [ (7, Rigid (0, 0)) ])
        (solve ~hypotheses:[]
           [ le i (Flex (7, 0)); le (Flex (7, 0)) (Rigid (0, 1)) ]));
  it "should solve a metavariable through another one" (fun () ->
      (* j ≤ Y ≤ X: both become j. *)
      assert_eq
        ~expected:(Ok [ (1, Rigid (1, 0)); (2, Rigid (1, 0)) ])
        (Result.map (List.sort compare)
           (solve ~hypotheses:[]
              [ le j (Flex (1, 0)); le (Flex (1, 0)) (Flex (2, 0)) ])));
  it "should take an upper bound when there is no lower bound" (fun () ->
      assert_eq
        ~expected:(Ok [ (3, Rigid (0, 0)) ])
        (solve ~hypotheses:[] [ le (Flex (3, 0)) i ]));
  it "should find a rigid below a strict upper bound in the hypotheses"
    (fun () ->
      (* j < i ⊢ ↑ X ≤ i gives X = j. *)
      assert_eq
        ~expected:(Ok [ (4, Rigid (1, 0)) ])
        (solve ~hypotheses:[ lt j i ] [ le (Flex (4, 1)) i ]);
      (* Without such a hypothesis there is none. *)
      require
        (Result.is_error (solve ~hypotheses:[] [ le (Flex (4, 1)) i ]))
        "↑ X ≤ i has no solution without a size below i");
  it "should reject constraints that the hypotheses do not imply" (fun () ->
      require
        (Result.is_error (solve ~hypotheses:[] [ le (Rigid (0, 1)) i ]))
        "↑ i ≤ i";
      require
        (Result.is_ok (solve ~hypotheses:[ lt j i ] [ le (Rigid (1, 1)) i ]))
        "↑ j ≤ i";
      require
        (Result.is_error (solve ~hypotheses:[] [ le j i ]))
        "unrelated rigids");
  it "should detect constraints that are contradictory on their own" (fun () ->
      require (not (consistent (le Infinity i))) "∞ ≤ i";
      require (consistent (le i Infinity)) "i ≤ ∞";
      require (not (consistent (lt Infinity Infinity))) "∞ < ∞ is refused";
      require (consistent (le Infinity Infinity)) "∞ ≤ ∞");
  it "should solve a metavariable above ∞ to ∞" (fun () ->
      assert_eq
        ~expected:(Ok [ (5, Infinity) ])
        (solve ~hypotheses:[] [ le Infinity (Flex (5, 0)) ]));
  it "should leave an unbounded metavariable unsolved" (fun () ->
      assert_eq ~expected:(Ok [])
        (solve ~hypotheses:[] [ le (Flex (6, 0)) Infinity ]));
  it "should report an exhausted budget apart from a failure" (fun () ->
      match
        solve ~budget:3
          ~hypotheses:[ lt j i ]
          [ le i (Flex (1, 0)); le (Flex (1, 0)) (Flex (2, 0)) ]
      with
      | exception Resource_exhausted -> ()
      | _ -> Test.fail "expected Resource_exhausted")
