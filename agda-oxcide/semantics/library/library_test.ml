open Test_support

let every_embedded_module_lexes_and_parses () =
  List.iter
    (fun name ->
      match Library.find name with
      | None -> failf "%s is listed but has no source" name
      | Some text ->
          let tokens = Lex.scan (Source.of_string text) in
          require (not (Lex.has_errors tokens)) (name ^ " has lexical errors");
          let file = Parse.parse tokens in
          (match Parse.header file with
          | Some (header, _) ->
              equal_string ~expected:name (Parse.name_text tokens header)
          | None -> failf "%s has no module header" name);
          require (Parse.declarations file <> []) (name ^ " is empty"))
    Library.names

let unknown_modules_are_not_invented () =
  require
    (Library.find "Agda.Builtin.Missing" = None)
    "an unknown module resolved";
  require (Library.find "" = None) "the empty name resolved"

let the_builtin_set_is_explicit () =
  List.iter
    (fun name ->
      require (List.mem name Library.names) (name ^ " is not embedded"))
    [
      "Agda.Builtin.Bool";
      "Agda.Builtin.Nat";
      "Agda.Builtin.List";
      "Agda.Builtin.Maybe";
      "Agda.Builtin.Equality";
      "Agda.Builtin.Unit";
      "Agda.Builtin.Sigma";
      "Agda.Builtin.Strict";
    ]

let () =
  describe "library"
    [
      it "should ensure that every embedded module lexes and parses"
        every_embedded_module_lexes_and_parses;
      it "should ensure that unknown modules are not invented"
        unknown_modules_are_not_invented;
      it "should ensure that the builtin set is explicit"
        the_builtin_set_is_explicit;
    ]
