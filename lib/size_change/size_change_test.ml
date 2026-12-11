let describe, assert_eq = Test.(describe, assert_eq)
let require, equal_int = Test.(require, equal_int)
let raises, invalid_argument = Test.(raises, invalid_argument)
let measure_allocation = Test.measure_allocation

open Size_change

(* Calls between four functions of two parameters, cells as order codes. *)
type call = { from : int; into : int; codes : int list }

let () =
  describe "size_change" @@ fun it ->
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
  it "should ensure that comparisons compose like paths" (fun () ->
      let all = [ Unknown; Le; Lt ] in
      List.iter
        (fun a ->
          (* ≤ is the identity and ? absorbs. *)
          assert_eq ~expected:a (compose_order Le a);
          assert_eq ~expected:a (compose_order a Le);
          assert_eq ~expected:Unknown (compose_order Unknown a);
          assert_eq ~expected:Unknown (compose_order a Unknown);
          (* best is idempotent and commutative. *)
          assert_eq ~expected:a (best a a);
          List.iter
            (fun b ->
              assert_eq ~expected:(best b a) (best a b);
              List.iter
                (fun c ->
                  (* Composition is associative and distributes over best. *)
                  assert_eq
                    ~expected:(compose_order a (compose_order b c))
                    (compose_order (compose_order a b) c);
                  assert_eq
                    ~expected:(best (compose_order a b) (compose_order a c))
                    (compose_order a (best b c)))
                all)
            all)
        all;
      assert_eq ~expected:Lt (compose_order Lt Lt));
  it "should compute composition on cell codes" (fun () ->
      (* Conformance with `code-compose`, `code-best`, `column-pack`, and
         `order-pack` in size_change.agda. *)
      let code = function Unknown -> 0 | Le -> 1 | Lt -> 2 in
      let orders = [ Unknown; Le; Lt ] in
      List.iter
        (fun left ->
          List.iter
            (fun right ->
              let l = code left and r = code right in
              equal_int
                ~expected:(if l = 0 || r = 0 then 0 else max l r)
                (code (compose_order left right));
              equal_int ~expected:(max l r) (code (best left right)))
            orders)
        orders;
      let columns = 20_000 in
      require (not (uses_dense_rows ~rows:1 ~columns)) "expected sparse rows";
      let order column = List.nth orders (column mod 3) in
      let sparse = matrix ~rows:1 ~columns (fun _ column -> order column) in
      List.iter
        (fun column -> assert_eq ~expected:(order column) (get sparse 0 column))
        [ 0; 1; 2; 3; 4; 5; 4095; 4096; 16_383; 19_998; columns - 1 ]);
  it "should pack entries with the shifts and masks the word model reads"
    (fun () ->
      (* Conformance with `packed-value`, `unpacked-column`, and
         `unpacked-order` in size_change.agda. The expression restates the
         packing of `matrix_rows`. *)
      let largest = max_int lsr 2 in
      List.iter
        (fun column ->
          for code = 0 to 2 do
            let entry = (column lsl 2) lor code in
            equal_int ~expected:((column * 4) + code) entry;
            equal_int ~expected:column (entry lsr 2);
            equal_int ~expected:code (entry land 3)
          done)
        ([ 0; 1; 2; 3; 4095; 4096; largest - 1; largest ]
        @ List.init 60 (fun shift -> 1 lsl shift)
        @ List.init 61 (fun shift -> largest lsr shift)));
  it "should ensure that cells outside the matrix are unknown" (fun () ->
      let known = matrix ~rows:2 ~columns:3 (fun _ _ -> Lt) in
      for row = -2 to 4 do
        for column = -2 to 5 do
          let outside = row < 0 || row >= 2 || column < 0 || column >= 3 in
          if outside then assert_eq ~expected:Unknown (get known row column)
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
                               emit column Lt;
                               each rest
                         in
                         each cells [@nontail]))))
            [ [ 1; 1 ]; [ 2; 0 ]; [ columns ]; [ -1 ] ])
        [ 3; 20_000 ];
      invalid_argument (fun () ->
          ignore (matrix_rows ~rows:(-1) ~columns:2 (fun _ _ -> ()))));
  it "should compose sparse rows with dense and sparse rows" (fun () ->
      let wide = 144 in
      let first =
        matrix_rows ~rows:wide ~columns:wide (fun row emit ->
            emit row Le;
            if row + 2 < wide then emit (row + 2) Lt)
      in
      let compare right_rows =
        let second =
          matrix ~rows:right_rows ~columns:wide (fun row column ->
              if row + 1 = column then Le
              else if (2 * row) + 1 = column then Lt
              else Unknown)
        in
        let composed = compose ~first ~second in
        for row = 0 to right_rows - 1 do
          for column = 0 to wide - 1 do
            let expected = ref Unknown in
            for middle = 0 to wide - 1 do
              expected :=
                best !expected
                  (compose_order (get second row middle)
                     (get first middle column))
            done;
            assert_eq ~expected:!expected (get composed row column)
          done
        done
      in
      compare 3;
      compare wide;
      let graph = create () in
      add graph ~caller:0 ~callee:1 first;
      add graph ~caller:0 ~callee:1 first;
      equal_int ~expected:1 (edges graph));
  it "should compare matrices by their dimensions and cells" (fun () ->
      let square = of_rows [ [ Lt; Le ]; [ Unknown; Le ] ] in
      require (equal square (of_rows [ [ Lt; Le ]; [ Unknown; Le ] ])) "same";
      require (not (equal square (of_rows [ [ Lt; Le ] ]))) "fewer rows";
      require
        (not (equal square (of_rows [ [ Lt ]; [ Unknown ] ])))
        "fewer columns";
      require
        (not (equal square (of_rows [ [ Le; Le ]; [ Unknown; Le ] ])))
        "another cell";
      (* Wide matrices keep their known cells sparsely. *)
      let wide cell =
        matrix_rows ~rows:200 ~columns:200 (fun row emit -> emit row cell)
      in
      require (equal (wide Lt) (wide Lt)) "same sparse cells";
      require (not (equal (wide Lt) (wide Le))) "other sparse cells";
      (* A graph records a call again when its matrix differs only in
         dimensions. *)
      let graph = create () in
      add graph ~caller:0 ~callee:1 (of_rows [ [ Lt ] ]);
      add graph ~caller:0 ~callee:1 (of_rows [ [ Lt; Unknown ] ]);
      add graph ~caller:0 ~callee:1 (of_rows [ [ Lt ]; [ Unknown ] ]);
      equal_int ~expected:3 (edges graph));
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
  it "should compose sparse matrices whose middle dimensions differ" (fun () ->
      (* [second] names middle arguments that [first] does not have; those
         relate nothing. *)
      let first =
        matrix_rows ~rows:150 ~columns:150 (fun row emit -> emit row Lt)
      in
      let second =
        matrix_rows ~rows:150 ~columns:200 (fun row emit ->
            emit row Le;
            emit (row + 50) Lt)
      in
      let composed = compose ~first ~second in
      for row = 0 to 149 do
        for column = 0 to 149 do
          let expected = ref Unknown in
          for middle = 0 to 149 do
            expected :=
              best !expected
                (compose_order (get second row middle) (get first middle column))
          done;
          assert_eq ~expected:!expected (get composed row column)
        done
      done);
  it "should check agrees with the closure by its definition" (fun () ->
      let order_of_code = function 0 -> Unknown | 1 -> Le | _ -> Lt in
      let call_generator =
        let open QCheck2.Gen in
        map3
          (fun from into codes -> { from; into; codes })
          (int_range 0 3) (int_range 0 3)
          (list_size (return 4) (int_range 0 2))
      in
      let call_matrix call =
        let codes = Array.of_list call.codes in
        matrix ~rows:2 ~columns:2 (fun row column ->
            order_of_code codes.((row * 2) + column))
      in
      (* Compose adjacent pairs to a fixed point, then find the least function
             with an idempotent self-call that decreases nothing. *)
      let reference_check calls =
        let edges =
          ref
            (List.map
               (fun call -> (call.from, call.into, call_matrix call))
               calls)
        in
        let known (caller, callee, relation) =
          List.exists
            (fun (other_caller, other_callee, other) ->
              other_caller = caller && other_callee = callee
              && equal other relation)
            !edges
        in
        let changed = ref true in
        while !changed do
          changed := false;
          List.iter
            (fun (caller, middle, first) ->
              List.iter
                (fun (other, callee, second) ->
                  let edge = (caller, callee, compose ~first ~second) in
                  if other = middle && not (known edge) then (
                    edges := edge :: !edges;
                    changed := true))
                !edges)
            !edges
        done;
        List.fold_left
          (fun failing (caller, callee, relation) ->
            if
              caller = callee && idempotent relation && not (decreases relation)
            then
              match failing with
              | Some other when other <= caller -> failing
              | _ -> Some caller
            else failing)
          None !edges
      in
      let checked calls =
        let graph = create () in
        List.iter
          (fun call ->
            add graph ~caller:call.from ~callee:call.into (call_matrix call))
          calls;
        check graph
      in
      let print_calls calls =
        String.concat "; "
          (List.map
             (fun call ->
               Printf.sprintf "%d->%d [%s]" call.from call.into
                 (String.concat " " (List.map string_of_int call.codes)))
             calls)
      in
      QCheck2.Test.check_exn
        ~rand:(Random.State.make [| 0x5c7 |])
        (QCheck2.Test.make ~name:"closure" ~count:2000 ~print:print_calls
           QCheck2.Gen.(list_size (int_range 0 7) call_generator)
           (fun calls -> checked calls = reference_check calls)));
  it "should ensure that matrices compose through every middle argument"
    (fun () ->
      (* f x y calls g y x; g a b calls h a. *)
      let first = of_rows [ [ Unknown; Le ]; [ Lt; Unknown ] ] in
      let second = of_rows [ [ Lt; Unknown ] ] in
      let composed = compose ~first ~second in
      equal_int ~expected:1 (rows composed);
      equal_int ~expected:2 (columns composed);
      assert_eq ~expected:Unknown (get composed 0 0);
      assert_eq ~expected:Lt (get composed 0 1);
      assert_eq ~expected:Unknown (get composed 5 5);
      let identity = of_rows [ [ Le; Unknown ]; [ Unknown; Le ] ] in
      require (equal (compose ~first ~second:identity) first) "right identity";
      require
        (equal (compose ~first:identity ~second:first) first)
        "left identity";
      require (idempotent identity) "the identity is not idempotent";
      require (not (decreases identity)) "the identity decreases");
  it "should ensure that composition agrees with its cell definition" (fun () ->
      (* The definition of composition, cell by cell, as the reference. *)
      let reference_compose ~first ~second =
        matrix ~rows:(rows second) ~columns:(columns first) (fun row column ->
            let result = ref Unknown in
            for middle = 0 to min (columns second) (rows first) - 1 do
              result :=
                best !result
                  (compose_order (get second row middle)
                     (get first middle column))
            done;
            !result)
      in
      (* Deterministic matrices over every order, with mismatched middle sizes. *)
      let generated ~seed ~rows ~columns =
        matrix ~rows ~columns (fun row column ->
            match
              ((seed * 31) + (row * 7) + (column * 13) + (seed * row * column))
              mod 3
            with
            | 0 -> Unknown
            | 1 -> Le
            | _ -> Lt)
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
      (* Every 2×2 pair, exhaustively. *)
      let all = [| Unknown; Le; Lt |] in
      let of_code code =
        matrix ~rows:2 ~columns:2 (fun row column ->
            let digit = (row * 2) + column in
            let rec power n = if n = 0 then 1 else 3 * power (n - 1) in
            all.(code / power digit mod 3))
      in
      for left = 0 to 80 do
        for right = 0 to 80 do
          let first = of_code left and second = of_code right in
          require
            (equal (compose ~first ~second) (reference_compose ~first ~second))
            "a 2×2 composition differs from its definition"
        done
      done);
  it "should ensure that structural recursion terminates" (fun () ->
      require (terminates [ (0, 0, [ [ Lt ] ]) ]) "f (suc n) = f n";
      require (terminates [ (0, 0, [ [ Lt; Unknown ] ]) ]) "an ignored argument";
      require
        (terminates [ (0, 1, [ [ Lt ] ]); (1, 0, [ [ Lt ] ]) ])
        "even and odd";
      require
        (terminates [ (0, 1, [ [ Le ] ]); (1, 0, [ [ Lt ] ]) ])
        "one decreasing step in a cycle");
  it "should ensure that lexicographic and permuted descent terminate"
    (fun () ->
      (* Ackermann: ack m (suc n) calls ack m n and ack (suc m) _ calls ack m _. *)
      require
        (terminates
           [
             (0, 0, [ [ Lt; Unknown ]; [ Unknown; Unknown ] ]);
             (0, 0, [ [ Le; Unknown ]; [ Unknown; Lt ] ]);
           ])
        "lexicographic descent";
      (* f (suc x) y = f y x: each call swaps, every two calls decrease both. *)
      require
        (terminates [ (0, 0, [ [ Unknown; Le ]; [ Lt; Unknown ] ]) ])
        "descent through a permutation");
  it "should ensure that loops without descent are reported" (fun () ->
      require (not (terminates [ (0, 0, [ [ Le ] ]) ])) "f n = f n";
      require (not (terminates [ (0, 0, [ [ Unknown ] ]) ])) "f n = f (g n)";
      require (not (terminates [ (0, 0, []) ])) "a constant loop";
      require
        (not (terminates [ (0, 1, [ [ Le ] ]); (1, 0, [ [ Le ] ]) ]))
        "mutual recursion without descent";
      require
        (not (terminates [ (0, 0, [ [ Unknown; Le ]; [ Le; Unknown ] ]) ]))
        "f x y = f y x";
      (* The least failing function is reported. *)
      assert_eq ~expected:(Some 1)
        (check
           (graph
              [ (3, 3, [ [ Le ] ]); (1, 1, [ [ Le ] ]); (2, 2, [ [ Lt ] ]) ]));
      require (terminates []) "an empty graph does not terminate");
  it "should ensure that calls between components are not closed" (fun () ->
      let chain = create ~max_edges:400 () in
      for index = 1 to 299 do
        add chain ~caller:index ~callee:(index - 1) (of_rows [ [ Le ] ])
      done;
      assert_eq ~expected:None (check chain);
      (* A failing loop is found behind and in front of a chain. *)
      let looping = create ~max_edges:400 () in
      for index = 1 to 150 do
        add looping ~caller:index ~callee:(index - 1) (of_rows [ [ Le ] ])
      done;
      add looping ~caller:75 ~callee:75 (of_rows [ [ Le ] ]);
      add looping ~caller:0 ~callee:0 (of_rows [ [ Lt ] ]);
      assert_eq ~expected:(Some 75) (check looping);
      (* Mutual recursion stays one component and keeps its closure. *)
      require
        (not
           (terminates
              [
                (0, 1, [ [ Le ] ]);
                (1, 2, [ [ Lt ] ]);
                (2, 0, [ [ Unknown ] ]);
                (3, 0, [ [ Lt ] ]);
              ]))
        "a cycle through an unknown argument";
      require
        (terminates
           [
             (0, 1, [ [ Le ] ]);
             (1, 2, [ [ Lt ] ]);
             (2, 0, [ [ Le ] ]);
             (3, 0, [ [ Le ] ]);
           ])
        "a cycle with one decreasing call");
  it "should ensure that duplicate calls and limits are bounded" (fun () ->
      let graph = create () in
      let call = of_rows [ [ Lt ] ] in
      add graph ~caller:0 ~callee:0 call;
      add graph ~caller:0 ~callee:0 (of_rows [ [ Lt ] ]);
      equal_int ~expected:1 (edges graph);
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
      invalid_argument (fun () ->
          ignore (matrix ~rows:(-1) ~columns:0 (fun _ _ -> Le)));
      invalid_argument (fun () ->
          ignore (matrix ~rows:0 ~columns:(-1) (fun _ _ -> Le))));
  it "should ensure that comparisons do not allocate" (fun () ->
      let call = of_rows [ [ Lt; Le ]; [ Unknown; Lt ] ] in
      measure_allocation "size_change_get" ~iterations:100_000 ~expected:200_000
        (fun () ->
          let total = ref 0 in
          for _ = 1 to 100_000 do
            match compose_order (get call 0 0) (get call 1 1) with
            | Lt -> total := !total + 2
            | Le -> total := !total + 1
            | Unknown -> ()
          done;
          !total))
