let describe, assert_eq = Test.(describe, assert_eq)
let require, equal_int = Test.(require, equal_int)
let raises, invalid_argument = Test.(raises, invalid_argument)
let measure_allocation = Test.measure_allocation

open Size_change

let () =
  describe "size_change" @@ fun it ->
  let d ?(usable = true) depth = decrease ~usable depth in
  let of_rows rows =
    let rows = Array.of_list (List.map Array.of_list rows) in
    matrix ~rows:(Array.length rows)
      ~columns:(if Array.length rows = 0 then 0 else Array.length rows.(0))
      (fun row column -> rows.(row).(column))
  in
  let graph calls =
    let graph = create () in
    List.iter
      (fun (caller, callee, rows) -> add graph ~caller ~callee (of_rows rows))
      calls;
    graph
  in
  let terminates calls = check (graph calls) = None in
  let compose = compose ~cutoff:0 and idempotent = idempotent ~cutoff:0 in
  let compose_order = compose_order ~cutoff:0 in
  it "should read back the depth and usability of an order" (fun () ->
      assert_eq ~expected:None (depth unknown);
      assert_eq ~expected:(Some 0) (depth le);
      require (not (usable le)) "le is not usable";
      assert_eq ~expected:(Some 1) (depth lt);
      require (usable lt) "lt is usable";
      List.iter
        (fun k ->
          assert_eq ~expected:(Some k) (depth (d k));
          assert_eq ~expected:(Some k) (depth (d ~usable:false k)))
        [ -16383; -2; -1; 0; 1; 2; 16383 ];
      (* Depths saturate. *)
      assert_eq ~expected:(Some 16383) (depth (d 20_000));
      assert_eq ~expected:(Some (-16383)) (depth (d (-20_000)));
      (* Raw increases and decreases keep any depth, as Agda's do. *)
      assert_eq ~expected:(Some (-1)) (depth (increase 1 le));
      assert_eq ~expected:(Some 3) (depth (increase (-2) lt));
      assert_eq ~expected:None (depth (increase 1 unknown));
      require (usable (set_usable true le)) "set_usable";
      assert_eq ~expected:unknown (set_usable true unknown));
  it "should cut off depths as Agda's decr does" (fun () ->
      (* With cutoff 0, depths are -0 to 1; with cutoff 2, -2 to 3. *)
      assert_eq ~expected:unknown (decr ~cutoff:0 ~usable:true (-1));
      assert_eq ~expected:le (decr ~cutoff:0 ~usable:false 0);
      assert_eq ~expected:lt (decr ~cutoff:0 ~usable:true 5);
      assert_eq ~expected:(d (-2)) (decr ~cutoff:2 ~usable:true (-2));
      assert_eq ~expected:unknown (decr ~cutoff:2 ~usable:true (-3));
      assert_eq ~expected:(d 3) (decr ~cutoff:2 ~usable:true 9));
  it "should compose comparisons as Agda's semiring does" (fun () ->
      let all =
        [
          unknown;
          le;
          lt;
          d 0;
          d ~usable:false 1;
          d (-1);
          d ~usable:false (-1);
          d 2;
        ]
      in
      List.iter
        (fun a ->
          (* Unknown absorbs and is the neutral element of best. *)
          assert_eq ~expected:unknown (compose_order unknown a);
          assert_eq ~expected:unknown (compose_order a unknown);
          assert_eq ~expected:a (best unknown a);
          assert_eq ~expected:a (best a unknown);
          assert_eq ~expected:unknown (worst unknown a);
          assert_eq ~expected:unknown (worst a unknown);
          require (not_worse a a) "not worse than itself";
          require (not_worse a unknown) "not worse than unknown";
          List.iter
            (fun b ->
              assert_eq ~expected:(compose_order b a) (compose_order a b))
            all)
        all;
      (* An increase followed by a larger decrease is a usable decrease:
         [suc y] for [y], then [x] for [suc (suc x)]. *)
      assert_eq ~expected:lt (compose_order (d ~usable:false (-1)) (d 2));
      assert_eq ~expected:lt (compose_order lt lt);
      assert_eq ~expected:unknown (compose_order (d ~usable:false (-1)) le);
      assert_eq ~expected:(d 0) (compose_order le (d 0));
      (* A usable decrease wins over an unusable larger one; otherwise the
         deeper wins and a tie keeps the first. *)
      assert_eq ~expected:lt (best (d ~usable:false 2) lt);
      assert_eq ~expected:lt (best lt (d ~usable:false 2));
      assert_eq ~expected:(d 2) (best lt (d 2));
      assert_eq ~expected:le (best le (d 0));
      assert_eq ~expected:(d 0) (best (d 0) le);
      (* The worse of two picks the unusable one unless it decreases more. *)
      assert_eq ~expected:le (worst le lt);
      assert_eq ~expected:lt (worst (d ~usable:false 2) lt);
      assert_eq ~expected:le (worst lt le);
      assert_eq ~expected:lt (worst (d ~usable:false 3) lt |> worst lt);
      assert_eq ~expected:(d 1) (worst (d 2) (d 1));
      (* Agda's notWorse. *)
      require
        (not_worse unknown (d (-1)))
        "unknown is not worse than an increase";
      require (not (not_worse unknown le)) "unknown is worse than le";
      require (not (not_worse le lt)) "le is worse than lt";
      require (not (not_worse le (d 0))) "unusable is worse than usable";
      require (not_worse (d 0) le) "usable is not worse";
      require (decreasing lt && not (decreasing le)) "decreasing";
      require (not (decreasing (d ~usable:false 1))) "an unusable decrease");
  it "should pack cells and sparse entries in sixteen bits" (fun () ->
      let columns = 20_000 in
      require (not (uses_dense_rows ~rows:1 ~columns)) "expected sparse rows";
      let order column =
        match column mod 4 with
        | 0 -> unknown
        | 1 -> le
        | 2 -> d (-16383)
        | _ -> d 16383
      in
      let sparse = matrix ~rows:1 ~columns (fun _ column -> order column) in
      let dense = matrix ~rows:2 ~columns:4 (fun _ column -> order column) in
      List.iter
        (fun column -> assert_eq ~expected:(order column) (get sparse 0 column))
        [ 0; 1; 2; 3; 4; 5; 4095; 4096; 16_383; 19_998; columns - 1 ];
      for column = 0 to 3 do
        assert_eq ~expected:(order column) (get dense 1 column)
      done);
  it "should ensure that cells outside the matrix are unknown" (fun () ->
      let known = matrix ~rows:2 ~columns:3 (fun _ _ -> lt) in
      for row = -2 to 4 do
        for column = -2 to 5 do
          let outside = row < 0 || row >= 2 || column < 0 || column >= 3 in
          if outside then assert_eq ~expected:unknown (get known row column)
        done
      done);
  it "should reject rows whose columns repeat, go back, or leave the matrix"
    (fun () ->
      List.iter
        (fun columns ->
          (* A narrow matrix stores dense rows, a wide one sparse rows. *)
          List.iter
            (fun cells ->
              invalid_argument (fun () ->
                  ignore
                    (matrix_rows ~rows:1 ~columns (fun _ emit ->
                         let rec each = function
                           | [] -> ()
                           | column :: rest ->
                               emit column lt;
                               each rest
                         in
                         each cells [@nontail]))))
            [ [ 1; 1 ]; [ 2; 0 ]; [ columns ]; [ -1 ] ])
        [ 3; 20_000 ];
      invalid_argument (fun () ->
          ignore (matrix_rows ~rows:(-1) ~columns:2 (fun _ _ -> ()))));
  (* The definition of composition, cell by cell: [best] over the middle
     parameters in increasing order, from unknown. *)
  let reference_compose ~first ~second =
    matrix ~rows:(rows second) ~columns:(columns first) (fun row column ->
        let result = ref unknown in
        for middle = 0 to min (columns second) (rows first) - 1 do
          result :=
            best !result
              (compose_order (get second row middle) (get first middle column))
        done;
        !result)
  in
  it "should compose sparse rows with dense and sparse rows" (fun () ->
      let wide = 144 in
      let first =
        matrix_rows ~rows:wide ~columns:wide (fun row emit ->
            emit row le;
            if row + 2 < wide then emit (row + 2) lt)
      in
      let compare right_rows =
        let second =
          matrix ~rows:right_rows ~columns:wide (fun row column ->
              if row + 1 = column then d 0
              else if (2 * row) + 1 = column then d ~usable:false (-1)
              else unknown)
        in
        require
          (equal (compose ~first ~second) (reference_compose ~first ~second))
          "sparse composition"
      in
      compare 3;
      compare wide);
  it "should compare matrices by their dimensions and cells" (fun () ->
      let square = of_rows [ [ lt; le ]; [ unknown; le ] ] in
      require (equal square (of_rows [ [ lt; le ]; [ unknown; le ] ])) "same";
      require (not (equal square (of_rows [ [ lt; le ] ]))) "fewer rows";
      require
        (not (equal square (of_rows [ [ lt ]; [ unknown ] ])))
        "fewer columns";
      require
        (not (equal square (of_rows [ [ le; le ]; [ unknown; le ] ])))
        "another cell";
      (* Wide matrices keep their known cells sparsely. *)
      let wide cell =
        matrix_rows ~rows:200 ~columns:200 (fun row emit -> emit row cell)
      in
      require (equal (wide lt) (wide lt)) "same sparse cells";
      require (not (equal (wide lt) (wide le))) "other sparse cells");
  it "should order matrices by their information as Agda does" (fun () ->
      let show = function
        | Less -> "less"
        | Less_equal -> "less or equal"
        | Equal -> "equal"
        | Greater_equal -> "greater or equal"
        | Greater -> "greater"
        | Any -> "any"
      in
      let compare left right =
        show (compare_information (of_rows left) (of_rows right))
      in
      Test.equal_string ~expected:"equal" (compare [ [ lt ] ] [ [ lt ] ]);
      Test.equal_string ~expected:"less" (compare [ [ unknown ] ] [ [ lt ] ]);
      Test.equal_string ~expected:"less" (compare [ [ le; lt ] ] [ [ lt; lt ] ]);
      Test.equal_string ~expected:"greater"
        (compare [ [ lt; le ] ] [ [ le; le ] ]);
      Test.equal_string ~expected:"any" (compare [ [ lt; le ] ] [ [ le; lt ] ]);
      (* Usability and depth that disagree are incomparable; a usable cell
         of the same depth is only greater or equal. *)
      Test.equal_string ~expected:"any"
        (compare [ [ d ~usable:false 2 ] ] [ [ lt ] ]);
      Test.equal_string ~expected:"greater or equal"
        (compare [ [ d 0 ] ] [ [ le ] ]);
      Test.equal_string ~expected:"less or equal"
        (compare [ [ le; lt ] ] [ [ d 0; lt ] ]);
      Test.equal_string ~expected:"any" (compare [ [ lt ] ] [ [ lt; lt ] ]);
      Test.equal_string ~expected:"equal" (compare [] []);
      (* Cell by cell, notWorse; an unknown cell is not worse than an
         increase. *)
      require
        (not_worse_matrix
           (of_rows [ [ lt; unknown ] ])
           (of_rows [ [ le; d (-1) ] ]))
        "not worse";
      require
        (not
           (not_worse_matrix
              (of_rows [ [ lt; unknown ] ])
              (of_rows [ [ le; le ] ])))
        "worse");
  it "should choose dense rows for small, empty, or short matrices" (fun () ->
      require (uses_dense_rows ~rows:128 ~columns:128) "small";
      require (uses_dense_rows ~rows:100_000 ~columns:0) "no columns";
      require (uses_dense_rows ~rows:81 ~columns:200) "within the cell budget";
      require (not (uses_dense_rows ~rows:82 ~columns:200)) "over the budget";
      (* Sparse rows refuse a row count that no array can index. *)
      raises ~expected:"Size_change.Resource_exhausted"
        ~matches:(function Resource_exhausted -> true | _ -> false)
        (fun () ->
          ignore
            (matrix_rows ~rows:Sys.max_array_length ~columns:200 (fun _ _ -> ()))));
  it "should ensure that composition agrees with its cell definition" (fun () ->
      let orders =
        [| unknown; le; lt; d (-1); d ~usable:false (-1); d 2; d 0 |]
      in
      let generated ~seed ~rows ~columns =
        matrix ~rows ~columns (fun row column ->
            orders.(((seed * 31) + (row * 7) + (column * 13)
                    + (seed * row * column))
                    mod Array.length orders))
      in
      let sizes = [ 0; 1; 2; 3; 5; 9 ] in
      List.iter
        (fun outer ->
          List.iter
            (fun middle ->
              List.iter
                (fun inner ->
                  for seed = 0 to 11 do
                    let first = generated ~seed ~rows:middle ~columns:inner in
                    let second =
                      generated ~seed:(seed + 5) ~rows:outer
                        ~columns:(middle + (seed mod 2))
                    in
                    require
                      (equal (compose ~first ~second)
                         (reference_compose ~first ~second))
                      (Printf.sprintf
                         "%dx%d · %dx%d differs from its definition" outer
                         (columns second) middle inner)
                  done)
                sizes)
            sizes)
        sizes;
      (* With a cutoff, composition is not associative, so the order of the
         products matters. *)
      let r = of_rows [ [ unknown; d ~usable:false (-1) ]; [ d 2; unknown ] ] in
      let r2 = compose ~first:r ~second:r in
      let r3 = compose ~first:r2 ~second:r in
      require
        (not
           (equal (compose ~first:r ~second:r3) (compose ~first:r3 ~second:r)))
        "composition with a cutoff is associative");
  it "should ensure that matrices compose through every middle argument"
    (fun () ->
      (* f x y calls g y x; g a b calls h a. *)
      let first = of_rows [ [ unknown; le ]; [ lt; unknown ] ] in
      let second = of_rows [ [ lt; unknown ] ] in
      let composed = compose ~first ~second in
      equal_int ~expected:1 (rows composed);
      equal_int ~expected:2 (columns composed);
      assert_eq ~expected:unknown (get composed 0 0);
      assert_eq ~expected:lt (get composed 0 1);
      let identity = of_rows [ [ le; unknown ]; [ unknown; le ] ] in
      require (equal (compose ~first ~second:identity) first) "right identity";
      require
        (equal (compose ~first:identity ~second:first) first)
        "left identity";
      require (idempotent identity) "the identity is not idempotent";
      require (not (decreases identity)) "the identity decreases");
  it "should ensure that structural recursion terminates" (fun () ->
      require (terminates [ (0, 0, [ [ lt ] ]) ]) "f (suc n) = f n";
      require (terminates [ (0, 0, [ [ lt; unknown ] ]) ]) "an ignored argument";
      require
        (terminates [ (0, 1, [ [ lt ] ]); (1, 0, [ [ lt ] ]) ])
        "even and odd";
      require
        (terminates [ (0, 1, [ [ le ] ]); (1, 0, [ [ lt ] ]) ])
        "one decreasing step in a cycle";
      require
        (not (terminates [ (0, 0, [ [ d ~usable:false 1 ] ]) ]))
        "an unusable decrease");
  it "should ensure that lexicographic and permuted descent terminate"
    (fun () ->
      require
        (terminates
           [
             (0, 0, [ [ lt; unknown ]; [ unknown; unknown ] ]);
             (0, 0, [ [ le; unknown ]; [ unknown; lt ] ]);
           ])
        "lexicographic descent";
      require
        (terminates [ (0, 0, [ [ unknown; le ]; [ lt; unknown ] ]) ])
        "descent through a permutation";
      (* f (suc (suc x)) y = f (suc y) x: an increase by one, then a
         decrease by two. Pinned Agda 2.8.0 accepts it. *)
      require
        (terminates
           [
             ( 0,
               0,
               [
                 [ d 0; unknown; unknown ];
                 [ unknown; unknown; d ~usable:false (-1) ];
                 [ unknown; d 2; unknown ];
               ] );
           ])
        "an increase cancelled by a larger decrease");
  it "should keep only the least informative calls, as Agda does" (fun () ->
      (* f (suc zero) y = f y zero: Agda keeps the call, which repeats
         without a decrease, and drops its square, which decreases. *)
      require
        (not
           (terminates
              [
                ( 0,
                  0,
                  [
                    [ d 0; unknown; unknown ];
                    [ unknown; unknown; le ];
                    [ unknown; lt; le ];
                  ] );
              ]))
        "the square is more informative";
      (* A call less informative than one recorded replaces it; one at
         least as informative is dropped. *)
      let graph = create () in
      add graph ~caller:0 ~callee:0 (of_rows [ [ lt ] ]);
      add graph ~caller:0 ~callee:0 (of_rows [ [ lt ] ]);
      add graph ~caller:0 ~callee:0 (of_rows [ [ d 2 ] ]);
      equal_int ~expected:1 (edges graph);
      add graph ~caller:0 ~callee:0 (of_rows [ [ le ] ]);
      equal_int ~expected:2 (edges graph);
      assert_eq ~expected:(Some 0) (check graph));
  it "should ensure that loops without descent are reported" (fun () ->
      require (not (terminates [ (0, 0, [ [ le ] ]) ])) "f n = f n";
      require (not (terminates [ (0, 0, [ [ unknown ] ]) ])) "f n = f (g n)";
      require (not (terminates [ (0, 0, []) ])) "a constant loop";
      require
        (not (terminates [ (0, 1, [ [ le ] ]); (1, 0, [ [ le ] ]) ]))
        "mutual recursion without descent";
      require
        (not (terminates [ (0, 0, [ [ unknown; le ]; [ le; unknown ] ]) ]))
        "f x y = f y x";
      require
        (not
           (terminates
              [
                (0, 1, [ [ le ] ]); (1, 2, [ [ lt ] ]); (2, 0, [ [ unknown ] ]);
              ]))
        "a cycle through an unknown argument";
      (* The least failing function is reported. *)
      assert_eq ~expected:(Some 1)
        (check
           (graph
              [ (3, 3, [ [ le ] ]); (1, 1, [ [ le ] ]); (2, 2, [ [ lt ] ]) ]));
      require (terminates []) "an empty graph does not terminate");
  it "should ensure that calls and their closure are bounded" (fun () ->
      let call = of_rows [ [ lt ] ] in
      let small = create ~max_edges:1 () in
      add small ~caller:0 ~callee:1 call;
      raises ~expected:"Size_change.Resource_exhausted"
        ~matches:(function Resource_exhausted -> true | _ -> false)
        (fun () -> add small ~caller:1 ~callee:0 call);
      (* The closure itself is bounded too. *)
      let closing = create ~max_edges:2 () in
      add closing ~caller:0 ~callee:1 call;
      add closing ~caller:1 ~callee:0 call;
      raises ~expected:"Size_change.Resource_exhausted"
        ~matches:(function Resource_exhausted -> true | _ -> false)
        (fun () -> ignore (check closing));
      (* A limit of zero is a graph that accepts no call. *)
      let empty = create ~max_edges:0 () in
      equal_int ~expected:0 (edges empty);
      raises ~expected:"Size_change.Resource_exhausted"
        ~matches:(function Resource_exhausted -> true | _ -> false)
        (fun () -> add empty ~caller:0 ~callee:0 call);
      invalid_argument (fun () -> ignore (create ~max_edges:(-1) ()));
      invalid_argument (fun () -> ignore (create ~cutoff:(-1) ()));
      invalid_argument (fun () ->
          ignore (matrix ~rows:(-1) ~columns:0 (fun _ _ -> le)));
      invalid_argument (fun () ->
          ignore (matrix ~rows:0 ~columns:(-1) (fun _ _ -> le))));
  it "should ensure that comparisons do not allocate" (fun () ->
      let call = of_rows [ [ lt; le ]; [ unknown; lt ] ] in
      measure_allocation "size_change_get" ~iterations:100_000 ~expected:200_000
        (fun () ->
          let total = ref 0 in
          for _ = 1 to 100_000 do
            let order = compose_order (get call 0 0) (get call 1 1) in
            if decreasing order then total := !total + 2
            else if order <> unknown then total := !total + 1
          done;
          !total))
