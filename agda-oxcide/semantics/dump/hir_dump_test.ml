let describe, equal_string, equal_int = Test.(describe, equal_string, equal_int)
let fail, failf = Test.(fail, failf)

let expect, to_equal, invalid_argument =
  Test.(expect, to_equal, invalid_argument)

let require = Test.require

let sample =
  {|
module Demo where
open import Agda.Builtin.Equality

data Choice : Set where
  left : Choice
  right : Choice

choose : {A : Set} → Choice → A → A → A
choose left x y = x
choose right x y = y

record Box (A : Set) : Set where
  constructor box
  field unbox : A

contents : {A : Set} → Box A → A
contents value = Box.unbox value

left-rule : {A : Set} (x y : A) → choose left x y ≡ x
left-rule x y = refl
|}

let checked ?(path = "Demo.agda") text =
  match Check.run ~path (Source.of_string text) with
  | Ok result -> result
  | Error diagnostic ->
      failf "check failed at %d:%d: %s" diagnostic.line diagnostic.column
        diagnostic.message

let rendered result =
  match Hir_dump.render result with
  | Ok text -> text
  | Error error -> fail (Hir_dump.error_message error)

let () =
  describe "hir-dump" @@ fun it ->
  it "should render a checked module with dependent binders and case trees"
    (fun () ->
      let result = checked sample in
      let remaining = Check.remaining_steps result in
      let actual = rendered result in
      Snap.check ~file:"hir_dump.snap"
        ~path:"agda-oxcide/semantics/dump/hir_dump.snap" actual;
      equal_string ~expected:actual (rendered result);
      equal_int ~expected:remaining (Check.remaining_steps result));
  it "should be independent of absolute source path and arena addresses"
    (fun () ->
      let first = checked ~path:"/one/build/Demo.agda" sample |> rendered in
      let again =
        checked ~path:"/somewhere/else/Demo.agda" sample |> rendered
      in
      equal_string ~expected:first again);
  it
    "should distinguish overloaded constructor occurrences by declaration order"
    (fun () ->
      let lines =
        checked
          {|
module Demo where
data First : Set where
  same : First
data Second : Set where
  same : Second
first : First
first = same
second : Second
second = same
|}
        |> rendered |> String.split_on_char '\n'
      in
      require
        (List.mem "definition \"Demo.same\"" lines)
        "missing first occurrence";
      require
        (List.mem "definition \"Demo.same\"#2" lines)
        "missing second occurrence";
      require
        (List.mem "  tree (body (con \"Demo.same\"#2))" lines)
        "the second reference did not retain its identity");
  it "should escape control characters while preserving visible UTF-8"
    (fun () ->
      let text =
        checked ~path:"visible-λ-\u{202e}-\027.agda"
          "id : {A : Set} → A → A\nid x = x\n"
        |> rendered
      in
      require
        (List.mem "definition \"visible-λ-\\u{202e}-\\x1b.id\""
           (String.split_on_char '\n' text))
        "the quoted name did not preserve visible text and escape controls";
      require (not (String.contains text '\027')) "raw escape byte in dump");
  it "should enforce output, node, and depth limits without partial output"
    (fun () ->
      let result = checked sample in
      let actual = rendered result in
      let bytes = String.length actual in
      expect (Hir_dump.render ~max_bytes:bytes result) |> to_equal (Ok actual);
      expect (Hir_dump.render ~max_bytes:(bytes - 1) result)
      |> to_equal (Error Hir_dump.Output_limit);
      expect (Hir_dump.render ~max_nodes:1 result)
      |> to_equal (Error Hir_dump.Node_limit);
      expect (Hir_dump.render ~max_depth:0 result)
      |> to_equal (Error Hir_dump.Depth_limit));
  it "should reject invalid budget overrides" (fun () ->
      let result = checked "module Demo where\n" in
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_bytes:(-1) result));
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_nodes:200_001 result));
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_depth:257 result)))
