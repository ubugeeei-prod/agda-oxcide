let describe, assert_eq = Test.(describe, assert_eq)

let () =
  describe "declaration warnings" @@ fun it ->
  let check ?(options = "") body =
    let source = Source.of_string (options ^ "module M where\n" ^ body) in
    Check.run ~path:"M.agda" source
  in
  (* The names of the warnings that checking the module reports, or its
     error. *)
  let warnings ?(options = "") body =
    match check ~options body with
    | Ok checked ->
        Ok
          (List.map
             (fun (diagnostic : Check.diagnostic) ->
               List.hd (String.split_on_char ' ' diagnostic.message))
             (Check.warnings checked))
    | Error diagnostic -> Error diagnostic.message
  in

  it "should report empty blocks and where blocks" (fun () ->
      assert_eq
        ~expected:
          (Ok
             [
               "[EmptyPostulate]";
               "[EmptyPrivate]";
               "[EmptyMutual]";
               "[EmptyWhere]";
             ])
        (warnings "postulate\nprivate\nmutual\nx : Set₁\nx = Set\n  where\n"));

  it "should report each kind of empty keyword block" (fun () ->
      (* Pinned Agda 2.8.0 also reports UselessOpaque for an empty opaque
         block, which agx leaves undecided. *)
      assert_eq
        ~expected:
          (Ok
             [
               "[EmptyAbstract]";
               "[EmptyInstance]";
               "[EmptyPrimitive]";
               "[EmptyGeneralize]";
               "[EmptyField]";
             ])
        (warnings
           "abstract\n\
            instance\n\
            primitive\n\
            variable\n\
            record R : Set where\n\
           \  field\n");
      (* agx refuses macros, so the empty macro block is read directly. *)
      assert_eq
        ~expected:(Some (Warnings.EmptyMacro, "Empty macro block."))
        (Declaration_warnings.empty_block Macro);
      assert_eq ~expected:None (Declaration_warnings.empty_block Opaque));

  it "should report open statements that private or abstract cannot affect"
    (fun () ->
      let sorted = Result.map (List.sort String.compare) in
      (* Pinned Agda 2.8.0 reports the same two warnings for each module. *)
      assert_eq
        ~expected:(Ok [ "[OpenImportPrivate]"; "[UselessPrivate]" ])
        (sorted
           (warnings
              "module N where\n  postulate A : Set\nprivate\n  open N public\n"));
      assert_eq
        ~expected:
          (Ok
             [
               "[OpenImportAbstract]";
               "[OpenImportAbstract]";
               "[UselessAbstract]";
             ])
        (sorted
           (warnings
              "module N where\n\
              \  postulate A : Set\n\
               abstract\n\
              \  open N\n\
              \  import Agda.Builtin.Nat\n")));

  it "should locate each private open warning at its first public keyword"
    (fun () ->
      let result =
        check
          "module N where\n\
          \  postulate A : Set\n\
           private\n\
          \  open N using () public public\n\
          \  open import Agda.Builtin.Nat using () public\n"
      in
      match result with
      | Error diagnostic -> Test.fail diagnostic.message
      | Ok checked ->
          let positions =
            Check.warnings checked
            |> List.filter_map (fun (diagnostic : Check.diagnostic) ->
                   if
                     String.starts_with ~prefix:"[OpenImportPrivate]"
                       diagnostic.message
                   then
                     Some (diagnostic.line, diagnostic.column, diagnostic.length)
                   else None)
          in
          assert_eq ~expected:[ (5, 19, 6); (6, 41, 6) ] positions);

  it "should look into nested blocks for what they change" (fun () ->
      (* An inner abstract block makes its definitions abstract, but a where
         block still changes under it. *)
      assert_eq ~expected:(Ok [ "[UselessAbstract]" ])
        (warnings "abstract\n  abstract\n    x : Set₁\n    x = Set\n");
      assert_eq ~expected:(Ok [])
        (warnings
           "abstract\n\
           \  abstract\n\
           \    x : Set₁\n\
           \    x = y\n\
           \      where\n\
           \        y : Set₁\n\
           \        y = Set\n");
      (* An instance block around an empty postulate declares nothing. *)
      assert_eq
        ~expected:(Ok [ "[EmptyPostulate]"; "[UselessInstance]" ])
        (warnings "postulate A : Set\ninstance\n  postulate\n"));

  it "should report private, abstract, and instance blocks with no effect"
    (fun () ->
      assert_eq ~expected:(Ok [ "[UselessAbstract]" ])
        (warnings "abstract\n  postulate A : Set\n");
      assert_eq
        ~expected:(Ok [ "[UselessPrivate]"; "[UnknownNamesInFixityDecl]" ])
        (warnings "private\n  infix 4 _+_\n");
      assert_eq ~expected:(Ok [])
        (warnings "private\n  x = Set\nabstract\n  y : Set₁\n  y = Set\n");
      assert_eq ~expected:(Ok [ "[UselessPrivate]" ])
        (warnings "private\n  private\n    x = Set\n");
      assert_eq ~expected:(Ok [ "[UselessPrivate]" ])
        (warnings "x : Set₁\nx = y\n  where\n  private\n    y = Set\n");
      (* Pinned Agda gives no warning for a definition without a signature
         in an instance block. *)
      assert_eq ~expected:(Ok [])
        (warnings "record C : Set where\npostulate c : C\ninstance\n  x = c\n"));

  it "should report fixities for names that the block does not declare"
    (fun () ->
      assert_eq ~expected:(Ok [ "[UnknownNamesInFixityDecl]" ])
        (warnings "infixl 5 _+_\n");
      assert_eq ~expected:(Ok [])
        (warnings "infixl 5 _+_\npostulate _+_ : Set → Set → Set\n"));

  it "should read syntax declarations and the blocks of module parameters"
    (fun () ->
      assert_eq ~expected:(Ok [ "[UnknownNamesInFixityDecl]" ])
        (warnings "postulate f : Set → Set\nsyntax f x = x !\ninfix 3 g\n");
      (* A let block in the type of a module alias's parameter is a block of
         its own. *)
      assert_eq ~expected:(Ok [ "[UnknownNamesInFixityDecl]" ])
        (warnings
           "module N (A : Set₁) where\n\
           \  B = A\n\
            module O (C : let infix 3 q\n\
           \                  z = Set₁ in z) = N C\n"));

  it "should report hidden generalizable variables" (fun () ->
      assert_eq ~expected:(Ok [ "[HiddenGeneralize]" ])
        (warnings "variable\n  {A} : Set\n"));

  it "should show only the warnings that the final options enable" (fun () ->
      assert_eq ~expected:(Ok [])
        (warnings ~options:"{-# OPTIONS -WnoEmptyPostulate #-}\n" "postulate\n");
      assert_eq ~expected:(Error "[EmptyPostulate] Empty postulate block.")
        (warnings
           ~options:"{-# OPTIONS -W ignore -WEmptyPostulate -Werror #-}\n"
           "postulate\n"));

  it "should reject modules as the warning rejection model" (fun () ->
      (* [rejects-under-error] and [rejects-without-error] in warnings.agda.
         Pinned Agda 2.8.0 rejects the first and the last two modules and
         accepts the other two. *)
      let body = "postulate\nprivate\n" in
      assert_eq ~expected:(Error "[EmptyPostulate] Empty postulate block.")
        (warnings
           ~options:"{-# OPTIONS -W ignore -WEmptyPostulate -Werror #-}\n" body);
      assert_eq ~expected:(Ok [ "[EmptyPostulate]" ])
        (warnings ~options:"{-# OPTIONS -W ignore -WEmptyPostulate #-}\n" body);
      assert_eq ~expected:(Ok [])
        (warnings ~options:"{-# OPTIONS -W ignore -Werror #-}\n" body);
      (* MissingDefinitions is an error warning in either mode. *)
      let missing = "postulate\n  A : Set\nx : A\n" in
      assert_eq ~expected:(Error "missing definition of x")
        (warnings ~options:"{-# OPTIONS -W ignore -Werror #-}\n" missing);
      assert_eq ~expected:(Error "missing definition of x")
        (warnings ~options:"{-# OPTIONS -W ignore #-}\n" missing))
