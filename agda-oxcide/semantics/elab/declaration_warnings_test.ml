let describe, assert_eq = Test.(describe, assert_eq)

let () =
  describe "declaration warnings" @@ fun it ->
  (* The names of the warnings that checking the module reports, or its
     error. *)
  let warnings ?(options = "") body =
    let source = Source.of_string (options ^ "module M where\n" ^ body) in
    match Check.run ~path:"M.agda" source with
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
