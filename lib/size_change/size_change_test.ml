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
  it "should agree with Agda's Order on every pair of sample orders" (fun () ->
      (* Agda.Termination.Order restated on [None] for unknown and
         [Some (u, k)] for [Decr u k], as the reference. *)
      let view o =
        match depth o with None -> None | Some k -> Some (usable o, k)
      in
      let make = function
        | None -> unknown
        | Some (usable, k) -> decrease ~usable k
      in
      let cut c u k =
        if k < -c then None else if k > c then Some (u, c + 1) else Some (u, k)
      in
      let times c a b =
        match (a, b) with
        | Some (u, k), Some (v, l) -> cut c (u || v) (k + l)
        | _ -> None
      in
      let max_o a b =
        match (a, b) with
        | Some (false, _), Some (true, l) when l > 0 -> b
        | Some (true, k), Some (false, _) when k > 0 -> a
        | Some (_, k), Some (_, l) -> if l > k then b else a
        | None, _ -> b
        | _, None -> a
      in
      let min_o a b =
        match (a, b) with
        | None, _ | _, None -> None
        | Some (false, k), Some (true, l) -> if k <= 0 || k <= l then a else b
        | Some (true, k), Some (false, l) -> if l <= 0 || l <= k then b else a
        | Some (u, k), Some (_, l) -> Some (u, min k l)
      in
      let not_worse_o a b =
        match (a, b) with
        | _, None -> true
        | None, Some (_, k) -> k < 0
        | Some (u, l), Some (v, k) -> k < 0 || (l >= k && (u || not v))
      in
      let samples =
        None
        :: List.concat_map
             (fun k -> [ Some (false, k); Some (true, k) ])
             [ -3; -2; -1; 0; 1; 2; 3 ]
      in
      List.iter
        (fun a ->
          List.iter
            (fun b ->
              for c = 0 to 2 do
                assert_eq
                  ~expected:(make (times c a b))
                  (Size_change.compose_order ~cutoff:c (make a) (make b))
              done;
              assert_eq ~expected:(make (max_o a b)) (best (make a) (make b));
              assert_eq ~expected:(make (min_o a b)) (worst (make a) (make b));
              assert_eq ~expected:(not_worse_o a b)
                (not_worse (make a) (make b));
              assert_eq ~expected:a (view (make a)))
            samples)
        samples;
      (* Decreasing means usable and positive. *)
      List.iter
        (fun a ->
          assert_eq
            ~expected:(match a with Some (true, k) -> k > 0 | _ -> false)
            (decreasing (make a)))
        samples;
      (* Saturation at the edges of the sixteen-bit cell. *)
      assert_eq ~expected:(Some 16383) (depth (d 16383));
      assert_eq ~expected:(Some 16383) (depth (d 16384));
      assert_eq ~expected:(Some (-16383)) (depth (d (-16383)));
      assert_eq ~expected:(Some (-16383)) (depth (d (-16384)));
      (* Agda's partial order on two cells, folded with [seqPO]. *)
      let order a b =
        match (a, b) with
        | None, None -> `Eq
        | None, _ -> `Lt
        | _, None -> `Gt
        | Some (u, k), Some (v, l) -> (
            let flag =
              match (u, v) with
              | false, true -> `Lt
              | true, false -> `Gt
              | _ -> `Eq
            and level = if k < l then `Lt else if k > l then `Gt else `Eq in
            match (flag, level) with
            | `Lt, `Lt -> `Lt
            | `Gt, `Gt -> `Gt
            | `Eq, `Eq -> `Eq
            | (`Lt | `Eq), (`Lt | `Eq) -> `Le
            | (`Gt | `Eq), (`Gt | `Eq) -> `Ge
            | _ -> `Any)
      in
      let sequence a b =
        match (a, b) with
        | `Any, _ | _, `Any -> `Any
        | `Eq, x | x, `Eq -> x
        | `Lt, (`Lt | `Le) | `Le, `Lt -> `Lt
        | `Le, `Le -> `Le
        | `Ge, `Ge -> `Ge
        | `Gt, (`Gt | `Ge) | `Ge, `Gt -> `Gt
        | _ -> `Any
      in
      let tag = function
        | Less -> `Lt
        | Less_equal -> `Le
        | Equal -> `Eq
        | Greater_equal -> `Ge
        | Greater -> `Gt
        | Any -> `Any
      in
      let pairs =
        [
          None; Some (false, 0); Some (true, 0); Some (true, 1); Some (false, 2);
        ]
      in
      List.iter
        (fun a1 ->
          List.iter
            (fun b1 ->
              List.iter
                (fun a2 ->
                  List.iter
                    (fun b2 ->
                      let left = of_rows [ [ make a1; make a2 ] ]
                      and right = of_rows [ [ make b1; make b2 ] ] in
                      let skip a b = a = None && b = None in
                      let expected =
                        List.fold_left
                          (fun acc (a, b) ->
                            if skip a b then acc else sequence acc (order a b))
                          `Eq
                          [ (a1, b1); (a2, b2) ]
                      in
                      if tag (compare_information left right) <> expected then
                        Test.failf "compare_information differs from Agda's";
                      require
                        (not_worse_matrix left right
                        = (not_worse_o a1 b1 && not_worse_o a2 b2))
                        "not_worse_matrix differs from Agda's")
                    pairs)
                pairs)
            pairs)
        pairs);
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
      (* A zero cell count cannot expose negative dimensions through allocation. *)
      List.iter
        (fun (rows, columns) ->
          invalid_argument (fun () ->
              ignore (matrix_rows ~rows ~columns (fun _ _ -> ()))))
        [ (-1, 2); (-1, 0); (0, -1) ]);
  it "should bound sparse columns independently of the number of entries"
    (fun () ->
      let columns = max_int lsr 17 in
      let sparse =
        matrix_rows ~rows:1 ~columns (fun _ emit ->
            emit 0 le;
            emit (columns - 1) lt)
      in
      assert_eq ~expected:le (get sparse 0 0);
      assert_eq ~expected:unknown (get sparse 0 (columns - 2));
      assert_eq ~expected:lt (get sparse 0 (columns - 1));
      raises ~expected:"Size_change.Resource_exhausted"
        ~matches:(function Resource_exhausted -> true | _ -> false)
        (fun () ->
          ignore (matrix_rows ~rows:1 ~columns:(columns + 1) (fun _ _ -> ()))));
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
  it "should visit the last dense column in a sparse product" (fun () ->
      let first = of_rows [ [ le; lt ] ] in
      let second =
        matrix_rows ~rows:1 ~columns:16_385 (fun _ emit -> emit 0 le)
      in
      require (equal first (compose ~first ~second)) "lost a dense column");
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
      require (not (uses_dense_rows ~rows:128 ~columns:129)) "one more column";
      require (not (uses_dense_rows ~rows:129 ~columns:128)) "one more row";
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
  it "should default to a cutoff of zero when closing mutual calls" (fun () ->
      (* An increase by one needs the full two-step decrease back. At
         cutoff zero the closure retains only one step of that decrease. *)
      let cycle graph =
        add graph ~caller:0 ~callee:1 (of_rows [ [ d (-1) ] ]);
        add graph ~caller:1 ~callee:0 (of_rows [ [ d 2 ] ]);
        check graph
      in
      assert_eq ~expected:(Some 0) (cycle (create ()));
      assert_eq ~expected:None (cycle (create ~cutoff:1 ())));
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
  it "should charge replacements against the default edge budget" (fun () ->
      let graph = create () in
      let record depth =
        add graph ~caller:0 ~callee:0 (of_rows [ [ d depth ] ])
      in
      for depth = 10_000 downto -9_999 do
        record depth
      done;
      equal_int ~expected:20_000 (edges graph);
      raises ~expected:"Size_change.Resource_exhausted"
        ~matches:(function Resource_exhausted -> true | _ -> false)
        (fun () -> record (-10_000)));
  it "should keep every cell and order every sparse row" (fun () ->
      (* Column 0 of dense and sparse rows, built cell by cell or by rows. *)
      let dense = of_rows [ [ lt; le ]; [ d (-1); unknown ] ] in
      assert_eq ~expected:lt (get dense 0 0);
      assert_eq ~expected:(d (-1)) (get dense 1 0);
      let sparse =
        matrix_rows ~rows:200 ~columns:200 (fun row emit ->
            emit 0 (d row);
            if row > 0 then emit row lt)
      in
      assert_eq ~expected:(d 0) (get sparse 0 0);
      assert_eq ~expected:(d 7) (get sparse 7 0);
      assert_eq ~expected:lt (get sparse 7 7);
      assert_eq ~expected:unknown (get sparse 7 8);
      (* Products that arrive out of column order: row 0 of [first] reaches
         column 5 and row 1 column 2, both from the same row of [second]. *)
      let first =
        matrix_rows ~rows:200 ~columns:200 (fun row emit ->
            if row = 0 then emit 5 lt else if row = 1 then emit 2 le)
      in
      let second =
        matrix_rows ~rows:1 ~columns:200 (fun _ emit ->
            emit 0 le;
            emit 1 (d 0))
      in
      let composed = compose ~first ~second in
      require
        (equal composed (reference_compose ~first ~second))
        "unordered products";
      assert_eq ~expected:lt (get composed 0 5);
      assert_eq ~expected:(d 0) (get composed 0 2);
      (* A dense [second] with a cell in column 0, through a sparse [first]. *)
      let composed = compose ~first ~second:(of_rows [ [ lt; unknown; le ] ]) in
      assert_eq ~expected:lt (get composed 0 5);
      (* [second] names middle arguments that [first] does not have; those
         relate nothing. *)
      let first =
        matrix_rows ~rows:150 ~columns:150 (fun row emit -> emit row lt)
      in
      let second =
        matrix_rows ~rows:150 ~columns:200 (fun row emit ->
            emit row le;
            emit (row + 50) lt)
      in
      require
        (equal (compose ~first ~second) (reference_compose ~first ~second))
        "middle dimensions differ";
      (* Sparse matrices compare and order on the cells either one knows. *)
      let wide cells =
        matrix_rows ~rows:1 ~columns:20_000 (fun _ emit ->
            let rec each = function
              | [] -> ()
              | (column, order) :: rest ->
                  emit column order;
                  each rest
            in
            each cells [@nontail])
      in
      require
        (compare_information (wide [ (3, lt) ]) (wide [ (3, lt); (9, le) ])
        = Less)
        "a cell only on the right";
      require
        (compare_information (wide [ (3, lt); (9, le) ]) (wide [ (3, lt) ])
        = Greater)
        "a cell only on the left";
      require
        (not (not_worse_matrix (wide [ (3, lt) ]) (wide [ (3, lt); (9, le) ])))
        "worse on the right";
      require (not (uses_dense_rows ~rows:129 ~columns:129)) "129 square";
      require (not (uses_dense_rows ~rows:1 ~columns:16_385)) "one long row";
      (* Up to the cutoff, a saturated depth still meets unknown as unknown. *)
      assert_eq ~expected:unknown
        (Size_change.compose_order ~cutoff:1 (d 16383) unknown));
  it "should bound the compositions of the closure" (fun () ->
      (* One self-call: the first round composes it with itself, finds
         nothing new, and stops after one composition. *)
      let looping budget =
        let graph = create ~max_compositions:budget () in
        add graph ~caller:0 ~callee:0 (of_rows [ [ lt ] ]);
        check graph
      in
      assert_eq ~expected:None (looping 1);
      raises ~expected:"Size_change.Resource_exhausted"
        ~matches:(function Resource_exhausted -> true | _ -> false)
        (fun () -> ignore (looping 0)));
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
