open Test_support

(* A directive with the spelling of each name in place of its token. *)
type parsed = {
  using : (bool * string) list option;
  hiding : (bool * string) list;
  renaming : (bool * string * string) list;
  public : bool;
  rest : int;
}

let directive text =
  let cursor = Cursor.cursor_of (Lex.scan (Source.of_string text)) in
  let directive = Directives.directive cursor in
  let spelling = Lex.text cursor.tokens in
  let names =
    List.map (fun (item : Concrete.item) -> (item.module_, spelling item.name))
  in
  {
    using = Option.map names directive.using;
    hiding = names directive.hiding;
    renaming =
      List.map
        (fun (rename : Concrete.rename) ->
          (rename.from.module_, spelling rename.from.name, spelling rename.to_))
        directive.renaming;
    public = directive.public;
    rest = cursor.count - cursor.position;
  }

let rejects text fragment =
  match directive text with
  | _ -> failf "accepted %S" text
  | exception Concrete.Error { message; _ } ->
      require
        (String.length fragment <= String.length message
        && String.sub message 0 (String.length fragment) = fragment)
        (Printf.sprintf "expected %S, got %S" fragment message)

let no_directive_opens_everything () =
  let parsed = directive "" in
  require (parsed.using = None) "an absent using restricted the names";
  require (parsed.hiding = [] && parsed.renaming = []) "names were invented";
  require (not parsed.public) "public was invented";
  (* What is not a directive is left for the caller. *)
  let parsed = directive "where x" in
  require (parsed.using = None && parsed.rest = 2) "a token was consumed"

let each_directive_keeps_its_names_in_order () =
  let parsed =
    directive "using (x; module M) hiding (y) renaming (z to w) public"
  in
  require
    (parsed.using = Some [ (false, "x"); (true, "M") ])
    "using lost a name, its order, or its module mark";
  require (parsed.hiding = [ (false, "y") ]) "hiding lost its name";
  require (parsed.renaming = [ (false, "z", "w") ]) "renaming lost its names";
  require parsed.public "public was dropped";
  require (parsed.rest = 0) "the directive was not read to its end"

let an_empty_using_opens_nothing () =
  let parsed = directive "using ()" in
  require (parsed.using = Some []) "an empty using was read as no using";
  let parsed = directive "hiding ()" in
  require
    (parsed.using = None && parsed.hiding = [])
    "an empty hiding hid names"

let directives_of_one_kind_are_joined () =
  let parsed = directive "using (a) hiding (b) using (c) hiding (d)" in
  require
    (parsed.using = Some [ (false, "a"); (false, "c") ])
    "the two using lists were not joined in order";
  require
    (parsed.hiding = [ (false, "b"); (false, "d") ])
    "the two hiding lists were not joined in order";
  let parsed = directive "renaming (a to b; module M to N) public public" in
  require
    (parsed.renaming = [ (false, "a", "b"); (true, "M", "N") ])
    "the renamings were not kept in order";
  require parsed.public "public twice was not public"

let malformed_directives_are_refused () =
  rejects "using x" "expected";
  rejects "using (x y)" "expected";
  rejects "renaming (x)" "expected";
  rejects "renaming (x to infixl 5 y)"
    "unsupported syntax: fixity in a renaming directive"

let () =
  describe "directives"
    [
      it "should ensure that no directive opens everything"
        no_directive_opens_everything;
      it "should ensure that each directive keeps its names in order"
        each_directive_keeps_its_names_in_order;
      it "should ensure that an empty using opens nothing"
        an_empty_using_opens_nothing;
      it "should ensure that directives of one kind are joined"
        directives_of_one_kind_are_joined;
      it "should ensure that malformed directives are refused"
        malformed_directives_are_refused;
    ]
