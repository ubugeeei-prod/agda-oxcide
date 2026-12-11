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
      | _ -> Test.fail "expected Resource_exhausted");
  let k = Rigid (2, 0) in
  it
    "should take the least upper bound of lower bounds relative to the \
     hypotheses" (fun () ->
      (* j < i and k < i: the least common bound of j and k is i. *)
      assert_eq
        ~expected:(Ok [ (1, Rigid (0, 0)) ])
        (solve
           ~hypotheses:[ lt j i; lt k i ]
           [ le j (Flex (1, 0)); le k (Flex (1, 0)) ]);
      (* Without a common bound there is none. *)
      require
        (Result.is_error
           (solve ~hypotheses:[] [ le j (Flex (1, 0)); le k (Flex (1, 0)) ]))
        "j and k have no least upper bound";
      (* A constant above a variable needs a common successor too. *)
      assert_eq
        ~expected:(Ok [ (1, Rigid (0, 1)) ])
        (solve ~hypotheses:[]
           [ le (Const 1) (Flex (1, 0)); le i (Flex (1, 0)) ]);
      assert_eq
        ~expected:(Ok [ (1, Rigid (0, 1)) ])
        (solve ~hypotheses:[]
           [ le (Rigid (0, 1)) (Flex (1, 0)); le (Const 1) (Flex (1, 0)) ]);
      assert_eq
        ~expected:(Ok [ (1, Rigid (0, 2)) ])
        (solve ~hypotheses:[]
           [ le (Rigid (0, 2)) (Flex (1, 0)); le i (Flex (1, 0)) ]);
      assert_eq
        ~expected:(Ok [ (1, Const 2) ])
        (solve ~hypotheses:[]
           [ le (Const 2) (Flex (1, 0)); le (Const 1) (Flex (1, 0)) ]);
      assert_eq
        ~expected:(Ok [ (1, Infinity) ])
        (solve ~hypotheses:[] [ le i (Flex (1, 0)); le Infinity (Flex (1, 0)) ]));
  it "should take the greatest lower bound of upper bounds" (fun () ->
      assert_eq
        ~expected:(Ok [ (1, Rigid (0, 0)) ])
        (solve ~hypotheses:[]
           [ le (Flex (1, 0)) i; le (Flex (1, 0)) (Rigid (0, 1)) ]);
      assert_eq
        ~expected:(Ok [ (1, Const 0) ])
        (solve ~hypotheses:[]
           [ le (Flex (1, 0)) (Const 0); le (Flex (1, 0)) i ]);
      assert_eq
        ~expected:(Ok [ (1, Const 0) ])
        (solve ~hypotheses:[]
           [ le (Flex (1, 0)) i; le (Flex (1, 0)) (Const 0) ]);
      assert_eq
        ~expected:(Ok [ (1, Const 1) ])
        (solve ~hypotheses:[]
           [ le (Flex (1, 0)) (Const 1); le (Flex (1, 0)) (Const 2) ]);
      (* Two unrelated variables have only zero below both, which is no
         solution upstream accepts. *)
      require
        (Result.is_error
           (solve ~hypotheses:[] [ le (Flex (1, 0)) j; le (Flex (1, 0)) k ]))
        "j and k have no greatest lower bound";
      (* k < j: k is the greatest size below both. *)
      assert_eq
        ~expected:(Ok [ (1, Rigid (2, 0)) ])
        (solve
           ~hypotheses:[ lt k j ]
           [ le (Flex (1, 0)) j; le (Flex (1, 0)) k ]));
  it "should find the nearest rigid below a strict bound" (fun () ->
      (* k < j < i ⊢ ↑ X ≤ i gives the nearest, j. *)
      assert_eq
        ~expected:(Ok [ (4, Rigid (1, 0)) ])
        (solve ~hypotheses:[ lt j i; lt k j ] [ le (Flex (4, 1)) i ]);
      (* ↑ ↑ X ≤ i reaches k. *)
      assert_eq
        ~expected:(Ok [ (4, Rigid (2, 0)) ])
        (solve ~hypotheses:[ lt j i; lt k j ] [ le (Flex (4, 2)) i ]));
  it "should reject negative cycles and inconsistent constraints" (fun () ->
      require
        (Result.is_error
           (solve ~hypotheses:[ lt i j; lt j i ] [ le i (Flex (1, 0)) ]))
        "hypotheses with a cycle";
      require
        (Result.is_error
           (solve ~hypotheses:[] [ le (Flex (1, 1)) (Flex (1, 0)) ]))
        "X + 1 ≤ X";
      require (Result.is_error (solve ~hypotheses:[] [ le Infinity i ])) "∞ ≤ i";
      require
        (Result.is_error (solve ~hypotheses:[ lt (Rigid (0, 1)) i ] []))
        "a contradictory hypothesis");
  it "should simplify every form of constraint as upstream does" (fun () ->
      let x = Flex (1, 0) and y = Flex (2, 0) in
      List.iter
        (fun (c, expected) -> assert_eq ~expected (consistent c))
        [
          (lt (Const 0) Infinity, true);
          (lt i Infinity, true);
          (lt x Infinity, true);
          (le (Const 1) (Const 2), true);
          (le (Const 2) (Const 1), false);
          (le Infinity (Const 1), false);
          (le (Rigid (0, 1)) (Const 2), true);
          (lt (Rigid (0, 2)) (Const 2), false);
          (le (Flex (1, 1)) (Const 2), true);
          (lt (Flex (1, 2)) (Const 2), false);
          (le Infinity i, false);
          (le (Const 0) i, true);
          (le (Const 1) i, true);
          (lt (Rigid (0, 1)) i, false);
          (le j i, true);
          (le (Flex (1, 2)) (Rigid (0, 1)), true);
          (le x (Rigid (0, 1)), true);
          (le Infinity x, true);
          (lt Infinity x, false);
          (le (Const 0) x, true);
          (le (Const 3) x, true);
          (le (Rigid (0, 1)) x, true);
          (le i (Flex (1, 2)), true);
          (le (Flex (2, 1)) x, true);
          (le y (Flex (1, 1)), true);
        ];
      (* A flexible variable below ∞ strictly must be finite, which leaves
         it unsolved. *)
      assert_eq ~expected:(Ok []) (solve ~hypotheses:[] [ lt x Infinity ]))
