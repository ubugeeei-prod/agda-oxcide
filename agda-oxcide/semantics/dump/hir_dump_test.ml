let describe, equal_string, equal_int = Test.(describe, equal_string, equal_int)
let fail, failf = Test.(fail, failf)
let assert_eq, invalid_argument = Test.(assert_eq, invalid_argument)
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
      Snap.check ~file:".snap/hir_dump.snap"
        ~path:"agda-oxcide/semantics/dump/.snap/hir_dump.snap" actual;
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
        (List.exists (String.starts_with ~prefix:"ctor #Demo.same : ") lines)
        "missing first occurrence";
      require
        (List.exists (String.starts_with ~prefix:"ctor #Demo.same#2 : ") lines)
        "missing second occurrence";
      require
        (List.mem "  return #Demo.same#2" lines)
        "the second reference did not retain its identity");
  it "should quote sigils and arrows in names and escape terminal controls"
    (fun () ->
      let examples =
        [
          ("λ#@→ ", "λ#@→ ");
          ("\"\n\r\t\027\127\255", "\\\"\\n\\r\\t\\x1b\\x7f\\xff");
          ("\u{0080}\u{009f}\u{00a0}", "\\u{80}\\u{9f}\u{00a0}");
          ("\u{061c}", "\\u{61c}");
          ( "\u{200a}\u{200b}\u{200f}\u{2010}",
            "\u{200a}\\u{200b}\\u{200f}\u{2010}" );
          ( "\u{2027}\u{2028}\u{202e}\u{202f}",
            "\u{2027}\\u{2028}\\u{202e}\u{202f}" );
          ( "\u{205f}\u{2060}\u{206f}\u{2070}",
            "\u{205f}\\u{2060}\\u{206f}\u{2070}" );
          ("\u{feff}", "\\u{feff}");
        ]
      in
      let name select = List.map select examples |> String.concat "-" in
      let text =
        checked
          ~path:(name fst ^ ".virtual")
          "id : {A : Set} → A → A\nid x = x\n"
        |> rendered
      in
      require
        (List.exists
           (String.starts_with ~prefix:("fn @\"" ^ name snd ^ ".id\" : "))
           (String.split_on_char '\n' text))
        "the quoted name did not preserve visible text and escape controls";
      require (not (String.contains text '\027')) "raw escape byte in dump");
  it "should quote a name for each reserved character on its own" (fun () ->
      let examples =
        [
          ("AZaz09'-_", "@AZaz09'-_.id");
          ("x[", "@\"x[.id\"");
          ("x{", "@\"x{.id\"");
          ("x:", "@\"x:.id\"");
          ("xλ", "@\"xλ.id\"");
          ("xμ", "@xμ.id");
          ("x←", "@\"x←.id\"");
          ("x⇿", "@\"x⇿.id\"");
          ("x∀", "@x∀.id");
          ("x⟨", "@\"x⟨.id\"");
          ("x⟩", "@\"x⟩.id\"");
          ("x\u{00a0}", "@\"x\u{00a0}.id\"");
          ("x\u{200d}", "@\"x\\u{200d}.id\"");
        ]
      in
      List.iter
        (fun (name, reference) ->
          let text =
            checked ~path:(name ^ ".virtual")
              "id : {A : Set} → A → A\nid x = x\n"
            |> rendered
          in
          let prefix = "fn " ^ reference ^ " : " in
          require
            (List.exists
               (String.starts_with ~prefix)
               (String.split_on_char '\n' text))
            (Printf.sprintf "expected %S for %S, got:\n%s" prefix name text))
        examples);
  it
    "should group application arguments, binder domains, and projection \
     receivers" (fun () ->
      let lines =
        checked
          {|
module Demo where
chain : {A : Set} (f g : A → A) (x : A) → A
chain f g x = f (g x)

apply : {A : Set} (f : A → A → A) (x : A) → A
apply f x = f x x

with-id : {A : Set} (f : (A → A) → A) → A
with-id f = f (λ x → x)

data Bit : Set where
  zero : Bit

record Wrap : Set where
  field
    content : Bit
open Wrap

id-record : Wrap → Wrap
id-record w = w

project : Wrap → Bit
project w = (id-record w) .content
|}
        |> rendered |> String.split_on_char '\n'
      in
      require
        (List.mem
           "fn @Demo.chain : {A : Set[@lzero]} → (f : (_ : %0) → %1) → (g : (_ \
            : %1) → %2) → (x : %2) → %3 {"
           lines)
        "a binder domain or codomain lost its arrow grouping";
      require
        (List.mem "  return %2 (%1 %0)" lines)
        "right application lost parentheses";
      require
        (List.mem "  return %1 %0 %0" lines)
        "left application was not flattened";
      require
        (List.mem "  return %0 (λ (x) → %0)" lines)
        "lambda argument lost parentheses";
      require
        (List.mem "  return (@Demo.id-record %0) .[@Demo.Wrap.content, 0]" lines)
        "projection receiver lost parentheses");
  it "should retain the value of a checked natural literal" (fun () ->
      let text =
        checked
          {|module Demo where
data Nat : Set where
  zero : Nat
  suc : Nat → Nat
{-# BUILTIN NATURAL Nat #-}
answer : Nat
answer = 42
|}
        |> rendered
      in
      require
        (List.mem "  return 42" (String.split_on_char '\n' text))
        "the definition body did not retain the natural literal");
  it "should render checked conversion primitives and solved word literals"
    (fun () ->
      let lines =
        checked ~path:"Words.agda"
          {|
module Words where
open import Agda.Builtin.Char.Properties
open import Agda.Builtin.String.Properties
open import Agda.Builtin.Word
open import Agda.Builtin.Word.Properties
open import Agda.Builtin.Float.Properties
open import Agda.Builtin.Reflection.Properties
open import Agda.Builtin.Equality
same : primWord64FromNat 4294967296 ≡ _
same = refl
|}
        |> rendered |> String.split_on_char '\n'
      in
      List.iter
        (fun suffix ->
          require
            (List.exists (String.ends_with ~suffix) lines)
            ("missing " ^ suffix))
        [
          "= word64-type";
          "= word64-from-nat";
          "= word64-to-nat";
          "= word64-to-nat-injective[#Agda.Builtin.Equality.refl]";
          "= char-to-nat-injective[#Agda.Builtin.Equality.refl]";
          "= string-to-list-injective[#Agda.Builtin.Equality.refl]";
          "= string-from-list-injective[#Agda.Builtin.Equality.refl]";
          "= float-to-word64-injective[#Agda.Builtin.Equality.refl]";
          "= meta-to-nat-injective[#Agda.Builtin.Equality.refl]";
          "= name-to-word64s-injective[#Agda.Builtin.Equality.refl]";
          "= word64[4294967296]";
        ]);
  it "should render name literals and the reflection primitives" (fun () ->
      let lines =
        checked ~path:"Names.agda"
          {|
module Names where
open import Agda.Builtin.Reflection
open import Agda.Builtin.Equality
same : primQNameEquality (quote Name) (quote Name) ≡ _
same = refl
|}
        |> rendered |> String.split_on_char '\n'
      in
      List.iter
        (fun fragment ->
          require
            (List.exists (fun line -> Test.contains line fragment) lines)
            ("missing " ^ fragment))
        [
          "= name-equal"; "= name-less"; "= show-name"; "= unevaluated"; "name[";
        ]);
  it "should snapshot literal branches, scoped bindings, and solved values"
    (fun () ->
      let source =
        {|{-# OPTIONS --safe --without-K #-}

module Values where

open import Agda.Builtin.Nat using (Nat; suc; _+_)
open import Agda.Builtin.Char using (Char)
open import Agda.Builtin.String using (String; primShowChar; primShowString; primStringToList)
open import Agda.Builtin.Int using (primShowInteger)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; _∷_; [])
open import Agda.Builtin.Strict using (primForceLemma)

classify : String → Nat
classify "" = 1
classify "猫😀" = 2
classify _ = 0

character : Char → Nat
character '猫' = 1
character _ = 0

escaped : primShowChar '\n' ≡ "'\\n'"
escaped = refl

quoted : primShowString "\\\"\DEL\n" ≡ "\"\\\\\\\"\\DEL\\n\""
quoted = refl

singleton : List Char
singleton = '猫' ∷ []

bound : Nat → Nat
bound n using next ← suc n = next

to-list : primStringToList "猫" ≡ ('猫' ∷ [])
to-list = refl

module OperatorShadowing where
  _>>=_ : {A B : Set} → A → (A → B) → B
  x >>= k = k x

  _>>_ : Nat → Nat → Nat
  x >> y = x + y

  sequence-shadowing : (do
    _>>_ ← (λ (_ _ : Nat) → 7)
    1
    2) ≡ 7
  sequence-shadowing = refl

record Based : Set₁ where
  field
    Carrier : Set
    elem : Carrier

record Wrapped (base : Based) : Set where
  field
    index : Nat
  module Elem where
    open Based base public

variable source : Based

keep : (r : Wrapped source) (open Wrapped r) →
       Nat → Elem.elem ≡ Elem.elem → Based.elem source ≡ Based.elem source
keep r n proof = proof

nat : Based
nat = record { Carrier = Nat ; elem = 0 }

wrapped : Wrapped nat
wrapped = record { index = 0 }

opened : keep wrapped 0 refl ≡ refl
opened = refl
|}
      in
      let lines =
        checked ~path:"Values.agda" source
        |> rendered |> String.split_on_char '\n'
      in
      (* Keep the selected primitive descriptors and the fixture's complete
         declaration and metavariable sections. *)
      let builtin line =
        String.starts_with ~prefix:"primitive @Agda.Builtin.Char.primCharType "
          line
        || String.starts_with
             ~prefix:"primitive @Agda.Builtin.Int.primShowInteger " line
        || String.starts_with
             ~prefix:"primitive @Agda.Builtin.Strict.primForceLemma " line
      in
      let rec fixture_lines = function
        | [] -> fail "missing the checked literal dispatch"
        | line :: _ as rest
          when String.starts_with ~prefix:"fn @Values.classify " line ->
            rest
        | _ :: rest -> fixture_lines rest
      in
      let actual =
        String.concat "\n"
          (List.filter builtin lines @ ("" :: fixture_lines lines))
      in
      Snap.check ~file:".snap/literal_values.snap"
        ~path:"agda-oxcide/semantics/dump/.snap/literal_values.snap" actual);
  it "should enforce exact limits on case trees and metavariable solutions"
    (fun () ->
      let result = checked sample in
      let actual = rendered result in
      let bytes = String.length actual in
      (* Fixed budgets for the checked snapshot above, including its imported
         definitions, case branches, and metavariable solutions. *)
      let nodes = 191 and depth = 13 in
      assert_eq ~expected:(Ok actual)
        (Hir_dump.render ~max_bytes:bytes ~max_nodes:nodes ~max_depth:depth
           result);
      List.iter
        (fun max_bytes ->
          assert_eq ~expected:(Error Hir_dump.Output_limit)
            (Hir_dump.render ~max_bytes result))
        [ 0; bytes - 1 ];
      List.iter
        (fun max_nodes ->
          assert_eq ~expected:(Error Hir_dump.Node_limit)
            (Hir_dump.render ~max_nodes result))
        [ 0; nodes - 1 ];
      List.iter
        (fun max_depth ->
          assert_eq ~expected:(Error Hir_dump.Depth_limit)
            (Hir_dump.render ~max_depth result))
        [ 0; depth - 1 ]);
  it "should name each exceeded limit in its message" (fun () ->
      assert_eq
        ~expected:
          [
            "HIR dump exceeded its byte limit";
            "HIR dump exceeded its node limit";
            "HIR dump exceeded its depth limit";
          ]
        (List.map Hir_dump.error_message
           [ Hir_dump.Output_limit; Node_limit; Depth_limit ]));
  it "should accept the exact node and depth limits of a single axiom"
    (fun () ->
      let result = checked "module Demo where\npostulate T : Set\n" in
      (* The traversal visits the definition, its sort, and the sort's level.
         The level is at depth two. *)
      assert_eq
        ~expected:(Ok (rendered result))
        (Hir_dump.render ~max_nodes:3 ~max_depth:2 result);
      assert_eq ~expected:(Error Hir_dump.Node_limit)
        (Hir_dump.render ~max_nodes:2 result);
      assert_eq ~expected:(Error Hir_dump.Depth_limit)
        (Hir_dump.render ~max_depth:1 result));
  it "should print the omega universe of a checked axiom" (fun () ->
      let text =
        checked
          "module Demo where\n\
           open import Agda.Primitive\n\
           postulate Large : Setω\n"
        |> rendered
      in
      require
        (List.mem "axiom @Demo.Large : Setω[0]"
           (String.split_on_char '\n' text))
        "the omega universe was omitted from the axiom type");
  it "should render copattern trees and the level and omega universes"
    (fun () ->
      (* Pinned Agda 2.8.0 checks this module. *)
      let lines =
        checked ~path:"Shapes.agda"
          {|{-# OPTIONS --level-universe --guardedness #-}
module Shapes where
open import Agda.Primitive

L : LevelUniv
L = Level

record Stream (A : Set) : Set where
  coinductive
  field
    head : A
    tail : Stream A
open Stream

repeat : {A : Set} → A → Stream A
head (repeat x) = x
tail (repeat x) = repeat x

big : Setω₁
big = Setω
|}
        |> rendered |> String.split_on_char '\n'
      in
      List.iter
        (fun expected ->
          require (List.mem expected lines) ("missing line " ^ expected))
        [
          "fn @Shapes.L : LevelUniv {";
          "  copattern @Shapes.Stream [@Shapes.repeat-head, \
           @Shapes.repeat-tail]";
          "fn @Shapes.big : Setω[1] {";
          "  return Setω[0]";
        ]);
  it "should print the proposition omega universe of a checked axiom" (fun () ->
      let text =
        checked
          "{-# OPTIONS --prop #-}\n\
           module Demo where\n\
           open import Agda.Primitive\n\
           postulate Proofs : Propω\n"
        |> rendered
      in
      require
        (List.mem "axiom @Demo.Proofs : Propω[0]"
           (String.split_on_char '\n' text))
        "the proposition omega universe was omitted from the axiom type");
  it "should render every sort that a metavariable solution can be" (fun () ->
      (* Pinned Agda 2.8.0 checks this module. *)
      let lines =
        checked ~path:"Sorts3.agda"
          {|{-# OPTIONS --prop --sized-types #-}
module Sorts3 where
open import Agda.Primitive
open import Agda.Builtin.Size
postulate
  P : Prop
  p : P
  Q : Propω
wrap : (A : Set₁) → A → A
wrap _ x = x
wrapω : (A : Setω) → A → A
wrapω _ x = x
wrapω₁ : (A : Setω₁) → A → A
wrapω₁ _ x = x
wrapω₂ : (A : Setω₂) → A → A
wrapω₂ _ x = x
prop : Prop
prop = wrap _ P
size : SizeUniv
size = wrapω _ Size
propω : Propω
propω = wrapω₁ _ Q
omega : Setω₁
omega = wrapω₂ _ Setω
|}
        |> rendered |> String.split_on_char '\n'
      in
      List.iter
        (fun suffix ->
          require
            (List.exists
               (fun line ->
                 String.starts_with ~prefix:"?" line
                 && String.ends_with ~suffix line)
               lines)
            ("missing solution " ^ suffix))
        [ "= Prop[level[0]]"; "= SizeUniv"; "= Propω[0]"; "= Setω[1]" ];
      (* Pinned Agda 2.8.0 checks this module too. *)
      let lines =
        checked ~path:"Levels.agda"
          {|{-# OPTIONS --level-universe #-}
module Levels where
open import Agda.Primitive
wrap : (A : Set₁) → A → A
wrap _ x = x
u : LevelUniv
u = wrap _ Level
|}
        |> rendered |> String.split_on_char '\n'
      in
      require
        (List.exists
           (fun line ->
             String.starts_with ~prefix:"?" line
             && String.ends_with ~suffix:"= LevelUniv" line)
           lines)
        "missing solution = LevelUniv");
  it "should name each natural builtin and render sorts written as terms"
    (fun () ->
      (* Pinned Agda 2.8.0 checks this module. *)
      let lines =
        checked ~path:"Builtins.agda"
          {|{-# OPTIONS --prop --sized-types #-}
module Builtins where
open import Agda.Primitive
open import Agda.Builtin.Nat
open import Agda.Builtin.Size
P : Set₁
P = Prop
Z : SizeUniv
Z = Size
lift : (ℓ : Level) → Set (lsuc ℓ)
lift ℓ = Set ℓ
|}
        |> rendered |> String.split_on_char '\n'
      in
      List.iter
        (fun (prefix, suffix) ->
          require
            (List.exists
               (fun line ->
                 String.starts_with ~prefix line
                 && String.ends_with ~suffix line)
               lines)
            ("missing " ^ prefix ^ " … " ^ suffix))
        [
          ("fn @Agda.Builtin.Nat._-_ :", "[builtin=nat-minus] {");
          ("fn @\"Agda.Builtin.Nat._==_\" :", "[builtin=nat-equal] {");
          ("fn @\"Agda.Builtin.Nat._<_\" :", "[builtin=nat-less] {");
          ("fn @Agda.Builtin.Nat.div-helper :", "[builtin=nat-div-helper] {");
          ("fn @Agda.Builtin.Nat.mod-helper :", "[builtin=nat-mod-helper] {");
          ("fn @Builtins.P : Set[@lsuc @lzero] {", "");
          ("  return Prop[@lzero]", "");
          ("fn @Builtins.Z : @Agda.Builtin.Size.SizeUniv {", "");
          ("fn @Builtins.lift : (ℓ : @Level) → Set[@lsuc %0] {", "");
          ("  return Set[%0]", "");
        ]);
  it "should name each cubical primitive" (fun () ->
      let lines =
        checked ~path:"Cubical.agda"
          "{-# OPTIONS --cubical #-}\n\
           module Cubical where\n\
           open import Agda.Primitive.Cubical\n\
           open import Agda.Builtin.Cubical.Path\n\
           open import Agda.Builtin.Cubical.Sub\n"
        |> rendered |> String.split_on_char '\n'
      in
      List.iter
        (fun (name, operation) ->
          let prefix = "primitive @Agda." ^ name ^ " : " in
          require
            (List.exists
               (fun line ->
                 String.starts_with ~prefix line
                 && String.ends_with ~suffix:(" = " ^ operation) line)
               lines)
            ("missing " ^ name ^ " = " ^ operation))
        [
          ("Primitive.Cubical.I", "interval");
          ("Primitive.Cubical.i0", "interval-zero");
          ("Primitive.Cubical.i1", "interval-one");
          ("Primitive.Cubical.primIMin", "interval-min");
          ("Primitive.Cubical.primIMax", "interval-max");
          ("Primitive.Cubical.primINeg", "interval-negation");
          ("Primitive.Cubical.primPOr", "partial-union");
          ("Primitive.Cubical.primComp", "composition");
          ("Primitive.Cubical.primTransp", "transport");
          ("Primitive.Cubical.primHComp", "homogeneous-composition");
          ("Primitive.Cubical.PathP.apply", "path-apply");
          ("Builtin.Cubical.Sub.primSubOut", "sub-out");
        ]);
  it "should render a quoted copy by its spelling and stamp" (fun () ->
      (* Pinned Agda 2.8.0 checks this module. *)
      let lines =
        checked ~path:"Copies.agda"
          {|module Copies where
open import Agda.Builtin.Reflection
module M where
  postulate x : Set
module N = M
q : Name
q = quote N.x
|}
        |> rendered |> String.split_on_char '\n'
      in
      require
        (List.mem "  return name[\"Copies.N.x\" 0]" lines)
        "missing the copied name literal");
  it "should reject invalid budget overrides" (fun () ->
      let result = checked "module Demo where\n" in
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_bytes:(-1) result));
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_bytes:((1024 * 1024) + 1) result));
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_nodes:(-1) result));
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_nodes:200_001 result));
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_depth:(-1) result));
      invalid_argument (fun () ->
          ignore (Hir_dump.render ~max_depth:257 result)));
  it "should snapshot universe levels and solved level values" (fun () ->
      let text =
        checked ~path:"Sorts.agda"
          {|module Sorts where
open import Agda.Primitive
id : {ℓ : Level} {A : Set ℓ} → A → A
id x = x
large : Set₁
large = id Set
lifted : (ℓ : Level) → Set (lsuc (ℓ ⊔ lzero))
lifted ℓ = id (Set ℓ)
|}
        |> rendered
      in
      Snap.check ~file:".snap/sorts.snap"
        ~path:"agda-oxcide/semantics/dump/.snap/sorts.snap" text)
