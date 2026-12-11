(* Sources for the builtin modules that every Agda program may import. They
   are embedded so a distributed agx needs no Agda installation. *)

let bool =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Bool where

data Bool : Set where
  false true : Bool

{-# BUILTIN BOOL  Bool  #-}
{-# BUILTIN FALSE false #-}
{-# BUILTIN TRUE  true  #-}
|}

let nat =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Nat where

open import Agda.Builtin.Bool

data Nat : Set where
  zero : Nat
  suc  : (n : Nat) → Nat

{-# BUILTIN NATURAL Nat #-}

infix  4 _==_ _<_
infixl 6 _+_ _-_
infixl 7 _*_

_+_ : Nat → Nat → Nat
zero  + m = m
suc n + m = suc (n + m)

{-# BUILTIN NATPLUS _+_ #-}

_-_ : Nat → Nat → Nat
n     - zero  = n
zero  - suc m = zero
suc n - suc m = n - m

{-# BUILTIN NATMINUS _-_ #-}

_*_ : Nat → Nat → Nat
zero  * m = zero
suc n * m = m + n * m

{-# BUILTIN NATTIMES _*_ #-}

_==_ : Nat → Nat → Bool
zero  == zero  = true
suc n == suc m = n == m
_     == _     = false

{-# BUILTIN NATEQUALS _==_ #-}

_<_ : Nat → Nat → Bool
_     < zero  = false
zero  < suc _ = true
suc n < suc m = n < m

{-# BUILTIN NATLESS _<_ #-}

div-helper : (k m n j : Nat) → Nat
div-helper k m  zero    j      = k
div-helper k m (suc n)  zero   = div-helper (suc k) m n m
div-helper k m (suc n) (suc j) = div-helper k m n j

{-# BUILTIN NATDIVSUCAUX div-helper #-}

mod-helper : (k m n j : Nat) → Nat
mod-helper k m  zero    j      = k
mod-helper k m (suc n)  zero   = mod-helper 0 m n m
mod-helper k m (suc n) (suc j) = mod-helper (suc k) m n j

{-# BUILTIN NATMODSUCAUX mod-helper #-}
|}

let list =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.List where

infixr 5 _∷_

data List {a} (A : Set a) : Set a where
  []  : List A
  _∷_ : (x : A) (xs : List A) → List A

{-# BUILTIN LIST List #-}
|}

let maybe =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Maybe where

data Maybe {a} (A : Set a) : Set a where
  just    : A → Maybe A
  nothing : Maybe A

{-# BUILTIN MAYBE Maybe #-}
|}

let equality =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Equality where

infix 4 _≡_

data _≡_ {a} {A : Set a} (x : A) : A → Set a where
  instance refl : x ≡ x

{-# BUILTIN EQUALITY _≡_ #-}
|}

let unit =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Unit where

record ⊤ : Set where
  instance constructor tt

{-# BUILTIN UNIT ⊤ #-}
|}

let sigma =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Sigma where

open import Agda.Primitive

record Σ {a b} (A : Set a) (B : A → Set b) : Set (a ⊔ b) where
  constructor _,_
  field
    fst : A
    snd : B fst

open Σ public

infixr 4 _,_

{-# BUILTIN SIGMA Σ #-}
|}

let strict =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Strict where

open import Agda.Builtin.Equality

primitive
  primForce      : ∀ {a b} {A : Set a} {B : A → Set b} (x : A) → (∀ x → B x) → B x
  primForceLemma : ∀ {a b} {A : Set a} {B : A → Set b} (x : A) (f : ∀ x → B x) → primForce x f ≡ f x
|}

let char =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Char where

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Bool using (Bool)

private
  primitive primCharType : Set

Char : Set
Char = primCharType

{-# BUILTIN CHAR Char #-}

primitive
  primCharToNat : Char → Nat
  primNatToChar : Nat → Char
  primCharEquality : Char → Char → Bool
  primIsLower primIsDigit primIsAlpha primIsSpace primIsAscii
    primIsLatin1 primIsPrint primIsHexDigit : Char → Bool
  primToUpper primToLower : Char → Char
|}

let char_properties =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Char.Properties where

open import Agda.Builtin.Char
open import Agda.Builtin.Equality

primitive
  primCharToNatInjective :
    ∀ a b → primCharToNat a ≡ primCharToNat b → a ≡ b
|}

let string =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.String where

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Bool using (Bool)
open import Agda.Builtin.Char using (Char)
open import Agda.Builtin.List using (List)
open import Agda.Builtin.Maybe using (Maybe)
open import Agda.Builtin.Sigma using (Σ)

private
  primitive primStringType : Set

String : Set
String = primStringType

{-# BUILTIN STRING String #-}

primitive
  primStringAppend : String → String → String
  primStringEquality : String → String → Bool
  primShowNat : Nat → String
  primShowChar : Char → String
  primShowString : String → String
  primStringToList : String → List Char
  primStringFromList : List Char → String
  primStringUncons : String → Maybe (Σ Char (λ _ → String))
|}

let string_properties =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.String.Properties where

open import Agda.Builtin.String
open import Agda.Builtin.Equality

primitive
  primStringToListInjective :
    ∀ a b → primStringToList a ≡ primStringToList b → a ≡ b
  primStringFromListInjective :
    ∀ a b → primStringFromList a ≡ primStringFromList b → a ≡ b
|}

let int =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Int where

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.String using (String)

infix 8 pos

data Int : Set where
  pos : Nat → Int
  negsuc : Nat → Int

{-# BUILTIN INTEGER Int #-}
{-# BUILTIN INTEGERPOS pos #-}
{-# BUILTIN INTEGERNEGSUC negsuc #-}

primitive primShowInteger : Int → String
|}

let word =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Word where

open import Agda.Builtin.Nat using (Nat)

private
  primitive primWord64Type : Set

Word64 : Set
Word64 = primWord64Type

{-# BUILTIN WORD64 Word64 #-}

primitive
  primWord64ToNat : Word64 → Nat
  primWord64FromNat : Nat → Word64
|}

let word_properties =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.Word.Properties where

open import Agda.Builtin.Word
open import Agda.Builtin.Equality

primitive
  primWord64ToNatInjective :
    ∀ a b → primWord64ToNat a ≡ primWord64ToNat b → a ≡ b
|}

let literal_converter ~module_ ~class_ ~input_module ~input ~function_ ~builtin
    =
  Printf.sprintf
    {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --no-guardedness --level-universe #-}

module Agda.Builtin.%s where

open import Agda.Primitive using (lsuc)
open import Agda.Builtin.%s using (%s)

record %s {a} (A : Set a) : Set (lsuc a) where
  field
    Constraint : %s → Set a
    %s : (literal : %s) → {{_ : Constraint literal}} → A

%s : ∀ {a} {A : Set a} {{r : %s A}} (literal : %s) →
     {{_ : %s.Constraint r literal}} → A
%s {{r}} literal {{p}} = %s.%s r literal {{p}}

{-# BUILTIN %s %s #-}
|}
    module_ input_module input class_ input function_ input function_ class_
    input class_ function_ class_ function_ builtin function_

(* Under --safe, Agda allows these postulates because the BUILTIN pragmas
   below define them. *)
let coinduction =
  {|{-# OPTIONS --cubical-compatible --safe --no-sized-types --guardedness --level-universe #-}

module Agda.Builtin.Coinduction where

infix 1000 ♯_

postulate
  ∞  : ∀ {a} (A : Set a) → Set a
  ♯_ : ∀ {a} {A : Set a} → A → ∞ A
  ♭  : ∀ {a} {A : Set a} → ∞ A → A

{-# BUILTIN INFINITY ∞  #-}
{-# BUILTIN SHARP    ♯_ #-}
{-# BUILTIN FLAT     ♭  #-}
|}

let modules =
  [
    ("Agda.Builtin.Bool", bool);
    ("Agda.Builtin.Nat", nat);
    ("Agda.Builtin.List", list);
    ("Agda.Builtin.Maybe", maybe);
    ("Agda.Builtin.Equality", equality);
    ("Agda.Builtin.Unit", unit);
    ("Agda.Builtin.Sigma", sigma);
    ("Agda.Builtin.Strict", strict);
    ("Agda.Builtin.Char", char);
    ("Agda.Builtin.Char.Properties", char_properties);
    ("Agda.Builtin.String", string);
    ("Agda.Builtin.String.Properties", string_properties);
    ("Agda.Builtin.Int", int);
    ("Agda.Builtin.Word", word);
    ("Agda.Builtin.Word.Properties", word_properties);
    ("Agda.Builtin.Coinduction", coinduction);
    ( "Agda.Builtin.FromNat",
      literal_converter ~module_:"FromNat" ~class_:"Number" ~input_module:"Nat"
        ~input:"Nat" ~function_:"fromNat" ~builtin:"FROMNAT" );
    ( "Agda.Builtin.FromNeg",
      literal_converter ~module_:"FromNeg" ~class_:"Negative"
        ~input_module:"Nat" ~input:"Nat" ~function_:"fromNeg" ~builtin:"FROMNEG"
    );
    ( "Agda.Builtin.FromString",
      literal_converter ~module_:"FromString" ~class_:"IsString"
        ~input_module:"String" ~input:"String" ~function_:"fromString"
        ~builtin:"FROMSTRING" );
  ]

let find : string -> string option =
  match Static_map.build (Array.of_list modules) with
  | Ok table -> fun name -> Static_map.find table name
  | Error _ -> fun name -> List.assoc_opt name modules

let names = List.map fst modules
