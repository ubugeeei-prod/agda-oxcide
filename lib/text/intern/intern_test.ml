open Test_support

let intern table spelling =
  Intern.intern table
    (Source.of_string spelling)
    ~start:0 ~length:(String.length spelling)

let resource_exhausted expected exercise =
  raises ~expected:"the configured intern resource limit"
    ~matches:(function
      | Intern.Resource_exhausted actual -> actual = expected | _ -> false)
    exercise

let equal_spellings_share_one_symbol () =
  let table = Intern.create ~capacity:512 in
  let source = Source.of_string "xxλ\000\255yy" in
  let first = Intern.intern table source ~start:2 ~length:4 in
  same first (intern table "λ\000\255");
  equal_string ~expected:"λ\000\255" (Intern.spelling table first);
  equal_int ~expected:1 (Intern.length table);
  equal_int ~expected:4 (Intern.retained_bytes table)

let all_byte_values_preserve_their_spelling () =
  let table = Intern.create ~capacity:512 in
  let symbols =
    Array.init 256 (fun byte ->
        let spelling = String.make 1 (Char.chr byte) in
        let symbol = intern table spelling in
        equal_string ~expected:spelling (Intern.spelling table symbol);
        same symbol (intern table spelling);
        symbol)
  in
  Array.iteri
    (fun byte symbol ->
      same symbol (intern table (String.make 1 (Char.chr byte))))
    symbols;
  equal_int ~expected:256 (Intern.length table);
  equal_int ~expected:256 (Intern.retained_bytes table)

let capacity_failure_preserves_existing_symbols () =
  let table = Intern.create ~capacity:1 in
  let empty = intern table "" in
  raises ~expected:"Capacity_exhausted"
    ~matches:(function Intern.Capacity_exhausted -> true | _ -> false)
    (fun () -> ignore (intern table "x"));
  same empty (Intern.intern table (Source.of_string "x") ~start:1 ~length:0);
  equal_int ~expected:1 (Intern.length table);
  equal_int ~expected:0 (Intern.retained_bytes table)

let byte_budget_counts_only_new_spellings () =
  let table =
    Intern.create_with_limits ~capacity:8 ~max_bytes:3 ~max_length:8
      ~max_bucket_length:8
  in
  let original = intern table "abc" in
  resource_exhausted Intern.Retained_bytes (fun () -> ignore (intern table "d"));
  same original (intern table "abc");
  ignore (intern table "");
  equal_int ~expected:2 (Intern.length table);
  equal_int ~expected:3 (Intern.retained_bytes table);
  equal_string ~expected:"abc" (Intern.spelling table original)

let spelling_budget_is_checked_before_insertion () =
  let table =
    Intern.create_with_limits ~capacity:8 ~max_bytes:64 ~max_length:3
      ~max_bucket_length:8
  in
  let original = intern table "abc" in
  resource_exhausted Intern.Spelling_bytes (fun () ->
      ignore (intern table "abcd"));
  same original (intern table "abc");
  equal_int ~expected:1 (Intern.length table);
  equal_int ~expected:3 (Intern.retained_bytes table)

let collision_failure_preserves_the_table () =
  let table =
    Intern.create_with_limits ~capacity:4 ~max_bytes:64 ~max_length:8
      ~max_bucket_length:1
  in
  let original = intern table "a" in
  (* These one-byte spellings have the same parity for every seed. The second
     insertion grows the table from one to two buckets before checking its cap. *)
  resource_exhausted Intern.Collision_chain (fun () ->
      ignore (intern table "c"));
  same original (intern table "a");
  equal_int ~expected:1 (Intern.length table);
  equal_int ~expected:1 (Intern.retained_bytes table);
  equal_string ~expected:"b" (Intern.spelling table (intern table "b"));
  same original (intern table "a")

let zero_limits_have_explicit_meaning () =
  let table =
    Intern.create_with_limits ~capacity:1 ~max_bytes:0 ~max_length:0
      ~max_bucket_length:1
  in
  let empty = intern table "" in
  same empty (intern table "");
  resource_exhausted Intern.Spelling_bytes (fun () -> ignore (intern table "x"));
  let no_chains =
    Intern.create_with_limits ~capacity:1 ~max_bytes:1 ~max_length:1
      ~max_bucket_length:0
  in
  resource_exhausted Intern.Collision_chain (fun () ->
      ignore (intern no_chains ""));
  equal_int ~expected:0 (Intern.length no_chains);
  equal_int ~expected:0 (Intern.retained_bytes no_chains);
  (* A capacity of zero is a store that holds nothing. *)
  let none = Intern.create ~capacity:0 in
  raises ~expected:"Capacity_exhausted"
    ~matches:(function Intern.Capacity_exhausted -> true | _ -> false)
    (fun () -> ignore (intern none "a"));
  equal_int ~expected:0 (Intern.length none)

let default_spelling_limit_is_enforced () =
  let table = Intern.create ~capacity:1 in
  let oversized = String.make ((1024 * 1024) + 1) 'x' in
  resource_exhausted Intern.Spelling_bytes (fun () ->
      ignore (intern table oversized));
  equal_int ~expected:0 (Intern.length table);
  equal_int ~expected:0 (Intern.retained_bytes table)

let owners_ranges_and_limits_are_checked () =
  let table = Intern.create ~capacity:1 in
  let foreign = intern (Intern.create ~capacity:1) "x" in
  invalid_argument (fun () -> ignore (Intern.spelling table foreign));
  List.iter
    (fun (start, length) ->
      (* The range check rejects it, before any byte is read. *)
      raises ~expected:"Intern: invalid byte range"
        ~matches:(function
          | Invalid_argument message ->
              String.equal message "Intern: invalid byte range"
          | _ -> false)
        (fun () ->
          ignore (Intern.intern table (Source.of_string "abc") ~start ~length)))
    [ (-1, 1); (0, -1); (max_int, 0); (1, max_int); (1, 3); (3, 1) ];
  List.iter
    (fun (capacity, max_bytes, max_length, max_bucket_length) ->
      invalid_argument (fun () ->
          ignore
            (Intern.create_with_limits ~capacity ~max_bytes ~max_length
               ~max_bucket_length)))
    [ (-1, 0, 0, 0); (0, -1, 0, 0); (0, 0, -1, 0); (0, 0, 0, -1) ];
  invalid_argument (fun () -> ignore (Intern.create ~capacity:(-1)))

let oversized_accounting_limits_do_not_overflow () =
  let table =
    Intern.create_with_limits ~capacity:max_int ~max_bytes:max_int
      ~max_length:max_int ~max_bucket_length:max_int
  in
  let original = intern table "abc" in
  same original (intern table "abc");
  equal_int ~expected:3 (Intern.retained_bytes table)

let dense_identities_are_canonical_and_owner_scoped () =
  let table = Intern.create ~capacity:3 in
  let first = intern table "first" in
  let second = intern table "second" in
  equal_int ~expected:0 (Intern.index table first);
  equal_int ~expected:1 (Intern.index table second);
  equal_int ~expected:0 (Intern.index table (intern table "first"));
  invalid_argument (fun () ->
      ignore (Intern.index (Intern.create ~capacity:1) first))

let lookup_misses_do_not_consume_capacity_or_identity () =
  let table = Intern.create ~capacity:1 in
  let lookup text =
    Intern.lookup table (Source.of_string text) ~start:0
      ~length:(String.length text)
  in
  for _ = 1 to 100 do
    require (lookup "missing" = None) "a missing spelling was invented"
  done;
  equal_int ~expected:0 (Intern.length table);
  equal_int ~expected:0 (Intern.retained_bytes table);
  let symbol = intern table "present" in
  same symbol (Option.get (lookup "present"));
  require (lookup "missing" = None) "a full table inserted a miss";
  equal_int ~expected:0 (Intern.index table symbol)

let[@inline never] intern_small_view table weak =
  let parent = String.make 1048576 'x' in
  Weak.set weak 0 (Some parent);
  let value = Text.of_string parent in
  Intern.intern_text table (Text.slice value ~byte_start:31 ~byte_length:3)

let validated_views_preserve_spelling_without_retaining_parents () =
  let table = Intern.create ~capacity:3 in
  let weak = Weak.create 1 in
  let symbol = intern_small_view table weak in
  Gc.full_major ();
  require (not (Weak.check weak 0)) "interning retained the view's large parent";
  equal_string ~expected:"xxx" (Intern.spelling table symbol);
  let store value =
    let value = Text.of_string value in
    Intern.intern_text table
      (Text.slice value ~byte_start:0 ~byte_length:(Text.byte_length value))
  in
  let composed = store "é" in
  same composed (store "é");
  require
    (not (Intern.same composed (store "é")))
    "interning silently normalized Unicode"

let () =
  describe "intern"
    [
      it "should ensure that equal spellings share one symbol"
        equal_spellings_share_one_symbol;
      it "should ensure that all byte values retain their spelling"
        all_byte_values_preserve_their_spelling;
      it "should ensure that capacity failures preserve existing symbols"
        capacity_failure_preserves_existing_symbols;
      it "should ensure that byte budgets count only new spellings"
        byte_budget_counts_only_new_spellings;
      it "should ensure that spelling limits precede insertion"
        spelling_budget_is_checked_before_insertion;
      it "should ensure that collision failures preserve the table"
        collision_failure_preserves_the_table;
      it "should ensure that zero limits have explicit meaning"
        zero_limits_have_explicit_meaning;
      it "should ensure that the default spelling limit is enforced"
        default_spelling_limit_is_enforced;
      it "should ensure that owners, ranges, and limits are checked"
        owners_ranges_and_limits_are_checked;
      it "should ensure that large accounting limits do not overflow"
        oversized_accounting_limits_do_not_overflow;
      it "should ensure that dense identities are canonical and owner-scoped"
        dense_identities_are_canonical_and_owner_scoped;
      it "should ensure that lookup misses do not consume capacity or identity"
        lookup_misses_do_not_consume_capacity_or_identity;
      it "should ensure that validated views preserve ownership and spelling"
        validated_views_preserve_spelling_without_retaining_parents;
    ]
