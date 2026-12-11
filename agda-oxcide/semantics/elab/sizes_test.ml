let describe = Test.describe

open Source_cases

let () =
  describe "sizes" @@ fun it ->
  let sized = "{-# OPTIONS --sized-types #-}\n" in
  let naturals =
    {|open import Agda.Builtin.Size
data SNat : Size → Set where
  zero : {i : Size} → SNat (↑ i)
  suc  : {i : Size} → SNat i → SNat (↑ i)
|}
  in
  let streams =
    {|open import Agda.Builtin.Size
record Stream (i : Size) (A : Set) : Set where
  coinductive
  field
    hd : A
    tl : {j : Size< i} → Stream j A
open Stream
|}
  in
  it "should ensure that the size builtins need --sized-types" (fun () ->
      rejects "{-# BUILTIN SIZEUNIV SizeUniv #-}\n" "--sized-types needed";
      rejects "open import Agda.Builtin.Size\n" "InfectiveImport";
      accepts ~options:sized
        "open import Agda.Builtin.Size\nu : SizeUniv\nu = Size\n";
      rejects ~options:sized
        "open import Agda.Builtin.Size\ndata D : SizeUniv where\n"
        "does not admit data");
  it "should ensure that size subtyping only goes up" (fun () ->
      accepts ~options:sized
        (naturals
       ^ "grow : {i : Size} → SNat i → SNat (↑ i)\n\
          grow n = n\n\
          forget : {i : Size} → SNat i → SNat ∞\n\
          forget n = n\n");
      rejects ~options:sized
        (naturals ^ "shrink : {i : Size} → SNat (↑ i) → SNat i\nshrink n = n\n")
        "!=<";
      (* A bounded size is below its bound, and a size coerces to a
         bounded size type by its value. *)
      accepts ~options:sized
        (naturals
       ^ "f : (i : Size) (j : Size< i) → SNat j → SNat i\n\
          f i j n = n\n\
          h : (i : Size) → Size< (↑ i)\n\
          h i = i\n");
      rejects ~options:sized
        (naturals ^ "below : (i : Size) → Size< i\nbelow i = i\n")
        "!=<");
  it "should ensure that a coinductive size index is contravariant" (fun () ->
      accepts ~options:sized
        (streams
       ^ "g : {A : Set} → Stream ∞ A → (i : Size) → Stream i A\ng s i = s\n");
      rejects ~options:sized
        (streams
       ^ "g : {A : Set} (i : Size) → Stream i A → Stream ∞ A\ng i s = s\n")
        "!=<");
  it "should ensure that size metavariables are solved by the solver" (fun () ->
      (* The arguments of [node] are solved from the subtrees. *)
      accepts ~options:sized
        {|open import Agda.Builtin.Size
data Tree : Size → Set where
  leaf : {i : Size} → Tree (↑ i)
  node : {i j : Size} → Tree i → Tree j → Tree (↑ (i ⊔ˢ j))
swap : {i j : Size} → Tree i → Tree j → Tree (↑ (i ⊔ˢ j))
swap l r = node r l
|};
      rejects ~options:sized
        (naturals
       ^ "f : {i : Size} → SNat i → SNat ∞\n\
          f zero = zero\n\
          f (suc {i} m) = f {i} zero\n")
        "Cannot solve size constraints");
  it "should ensure that sizes decrease for termination" (fun () ->
      accepts ~options:sized
        (naturals
       ^ "monus : {i : Size} → SNat i → SNat ∞ → SNat i\n\
          monus zero _ = zero\n\
          monus (suc m) zero = suc m\n\
          monus (suc m) (suc n) = monus m n\n\
          div : {i : Size} → SNat i → SNat ∞ → SNat i\n\
          div zero _ = zero\n\
          div (suc m) n = suc (div (monus m n) n)\n");
      rejects ~options:sized
        (naturals
       ^ "bad : {i : Size} → SNat i → SNat ∞\nbad {i} n = bad {i} n\n")
        "termination";
      (* A corecursive call at a smaller size is productive. *)
      accepts ~options:sized
        (streams
       ^ "repeat : {i : Size} {A : Set} → A → Stream i A\n\
          hd (repeat a) = a\n\
          tl (repeat a) = repeat a\n");
      rejects ~options:sized
        (streams
       ^ "bad : {i : Size} {A : Set} → A → Stream i A\n\
          hd (bad a) = a\n\
          tl (bad {i} a) = bad {i} a\n")
        "termination")
