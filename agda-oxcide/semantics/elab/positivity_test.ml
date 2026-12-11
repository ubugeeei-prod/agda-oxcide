let describe, assert_eq = Test.(describe, assert_eq)

open Source_cases

let () =
  describe "positivity" @@ fun it ->
  it "should ensure that strictly positive datatypes are accepted" (fun () ->
      accepts
        {|
data Tree : Set where
  leaf : Tree
  node : (ℕ → Tree) → Tree
data Rose : Set where
  rose : List Rose → Rose
data W (A : Set) (B : A → Set) : Set where
  sup : (a : A) → (B a → W A B) → W A B
|});
  it "should ensure that an occurrence left of an arrow is rejected" (fun () ->
      rejects "data Bad : Set where\n  bad : (Bad → ℕ) → Bad\n"
        "Bad is not strictly positive";
      rejects "data Bad : Set where\n  bad : ((Bad → ℕ) → ℕ) → Bad\n"
        "Bad is not strictly positive";
      rejects "data Bad (A : Set) : Set where\n  bad : (Bad A → A) → Bad A\n"
        "Bad is not strictly positive");
  it "should ensure that an occurrence under an unknown function is rejected"
    (fun () ->
      (* Nothing is known about how a variable uses its argument. *)
      rejects
        "data Bad (F : Set → Set) : Set where\n  bad : F (Bad F) → Bad F\n"
        "Bad is not strictly positive";
      rejects
        {|
Not : Set → Set
Not A = A → ⊥
data Bad : Set where
  bad : Not Bad → Bad
|}
        "Bad is not strictly positive");
  it "should ensure that positivity passes through positive parameters"
    (fun () ->
      accepts
        {|
data Pair (A B : Set) : Set where
  _,_ : A → B → Pair A B
data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A
data Term : Set where
  var : ℕ → Term
  app : Pair Term Term → Term
  opt : Maybe (List Term) → Term
|};
      (* The parameter of Neg is used negatively, so nesting through it is bad. *)
      rejects
        {|
data Neg (A : Set) : Set where
  neg : (A → ℕ) → Neg A
data Bad : Set where
  bad : Neg Bad → Bad
|}
        "Bad is not strictly positive");
  it "should find each parameter's own positivity in every field" (fun () ->
      (* Agda 2.8.0 decides each of these the same way. *)
      let nested container argument =
        container ^ "\ndata Bad : Set where\n  b : " ^ argument ^ " → Bad\n"
      in
      let not_positive container argument =
        rejects (nested container argument) "Bad is not strictly positive"
      in
      (* Left of an arrow in a codomain, and after another field. *)
      not_positive "data T (A : Set) : Set where\n  t : (ℕ → (A → ℕ)) → T A"
        "T Bad";
      not_positive "data T (A : Set) : Set where\n  t : ℕ → (A → ℕ) → T A"
        "T Bad";
      accepts
        (nested "data T (A : Set) : Set where\n  t : ((n : ℕ) → A) → T A"
           "T Bad");
      (* Two parameters are told apart. *)
      let pair =
        "data T2 (A B : Set) : Set where\n  t : (A → ℕ) → B → T2 A B"
      in
      accepts (nested pair "T2 ℕ Bad");
      not_positive pair "T2 Bad ℕ";
      (* A recursive occurrence passes each parameter in its own position. *)
      let recursive =
        "data P (A B : Set) : Set where\n\
        \  e : P A B\n\
        \  p : (B → ℕ) → P A B → A → P A B"
      in
      accepts (nested recursive "P Bad ℕ");
      not_positive recursive "P ℕ Bad");
  it "should pass a parameter through the parameters of other datatypes"
    (fun () ->
      let nested container argument =
        container ^ "\ndata Bad : Set where\n  b : " ^ argument ^ " → Bad\n"
      in
      let negative =
        "data Neg (A : Set) : Set where\n  neg : (A → ℕ) → Neg A\n"
      in
      (* Through a negative parameter, or one unknown outside abstract. *)
      rejects
        (nested
           (negative ^ "data T (A : Set) : Set where\n  t : Neg A → T A")
           "T Bad")
        "Bad is not strictly positive";
      rejects
        (nested
           "abstract\n\
           \  data Box (A : Set) : Set where\n\
           \    box : A → Box A\n\
            data T (A : Set) : Set where\n\
           \  t : Box A → T A"
           "T Bad")
        "Bad is not strictly positive";
      (* A negative parameter given a closed argument does not matter. *)
      accepts
        (nested
           (negative ^ "data T (A : Set) : Set where\n  t : Neg ℕ → A → T A")
           "T Bad");
      accepts
        (nested "data T (A : Set) : Set where\n  t : List A → T A" "T Bad");
      (* An occurrence anywhere in an argument of a negative parameter
         counts, also in a codomain, an application, or a lambda. *)
      let families =
        negative
        ^ "data Neg′ (F : ℕ → Set) : Set where\n\
          \  neg : (F 0 → ℕ) → Neg′ F\n\
           data Pos′ (F : ℕ → Set) : Set where\n\
          \  pos : F 0 → Pos′ F\n"
      in
      let field argument =
        nested
          (families ^ "data T (A : Set) : Set where\n  t : " ^ argument
         ^ " → T A")
          "T Bad"
      in
      List.iter
        (fun argument ->
          rejects (field argument) "Bad is not strictly positive")
        [ "Neg (ℕ → A)"; "Neg (List A)"; "Neg′ (λ n → A)" ];
      accepts (field "Pos′ (λ n → A)");
      (* A recursive occurrence in its own position, but at another type. *)
      rejects
        (nested
           "data L (A : Set) : Set where\n  a : A → L A\n  c : L (A → ℕ) → L A"
           "L Bad")
        "Bad is not strictly positive");
  it "should hide the positivity of an abstract datatype outside its scope"
    (fun () ->
      let box =
        "abstract\n  data Box (A : Set) : Set where\n    box : A → Box A\n"
      in
      accepts (box ^ "  data Good : Set where\n    good : Box Good → Good\n");
      rejects
        (box ^ "data Bad : Set where\n  bad : Box Bad → Bad\n")
        "Bad is not strictly positive");
  it "should ensure that mutual datatypes are checked together" (fun () ->
      accepts
        {|
data Even : Set
data Odd : Set
data Even where
  ezero : Even
  esuc : Odd → Even
data Odd where
  osuc : Even → Odd
|};
      rejects
        {|
data A : Set
data B : Set
data A where
  a : (B → ℕ) → A
data B where
  b : A → B
|}
        "is not strictly positive");
  it "should settle the parameters of a mutual group together" (fun () ->
      (* As in [Data.List.Kleene.Base], [A] of [_+] passes through [A *],
         which is defined later in the group. The implicit level argument
         of [A *] in the record field is a solved metavariable. *)
      accepts
        {|
open import Agda.Primitive
record _+ {a} (A : Set a) : Set a
data _* {a} (A : Set a) : Set a
record _+ A where
  inductive
  constructor _&_
  field
    head : A
    tail : A *
data _* A where
  [] : A *
  ∹_ : A + → A *
data T : Set where
  node : T + → T
|};
      (* A parameter may move to another position of a recursive
         occurrence. Agda 2.8.0 accepts this. *)
      accepts
        {|
data D (A B : Set) : Set where
  stop : D A B
  c : A → D B A → D A B
data T : Set where
  t : D T ℕ → T
|};
      (* A negative occurrence anywhere in the group makes the parameter
         negative for every datatype that passes it on. *)
      rejects
        {|
data S (A : Set) : Set
data P (A : Set) : Set
data P A where
  c : S A → P A
data S A where
  d : (A → ⊥) → S A
  e : P A → S A
data T : Set where
  node : P T → T
|}
        "T is not strictly positive, because it occurs in an argument of P";
      rejects
        {|
data D (A B : Set) : Set where
  stop : D A B
  c : (B → ⊥) → D B A → D A B
data T : Set where
  t : D T T → T
|}
        "T is not strictly positive, because it occurs in an argument of D");
  it "should reject a negative occurrence through a datatype defined earlier"
    (fun () ->
      rejects
        {|
data Left : Set
data Right : Set
data Left where
  left : Right → Left
data Right where
  right : (Left → ⊥) → Right
|}
        "Left is not strictly positive, because it occurs to the left of an \
         arrow in the type of the constructor right in the definition of \
         Right, which occurs in the type of the constructor left in the \
         definition of Left";
      rejects
        {|
mutual
  data Left : Set where
    left : Right → Left
  data Right : Set where
    right : (Left → ⊥) → Right
|}
        "Left is not strictly positive");
  it "should name the datatype whose cycle reaches the negative occurrence"
    (fun () ->
      rejects
        {|
data A : Set
data B : Set
data A where
  a : (B → ⊥) → A
data B where
  b : A → B
|}
        "A is not strictly positive, because it occurs in the type of the \
         constructor b in the definition of B, which occurs to the left of an \
         arrow in the type of the constructor a in the definition of A";
      rejects
        {|
data A : Set
data B : Set
data C : Set
data A where
  a : B → A
data B where
  b : C → B
data C where
  c : (A → ⊥) → C
|}
        "A is not strictly positive, because it occurs to the left of an arrow \
         in the type of the constructor c in the definition of C, which occurs \
         in the type of the constructor b in the definition of B, which occurs \
         in the type of the constructor a in the definition of A");
  it "should accept a negative occurrence that is on no cycle" (fun () ->
      accepts
        {|
data Ask : Set
data Answer : Set
data Ask where
  ask : (Answer → ⊥) → Ask
data Answer where
  answer : ℕ → Answer
|});
  it "should follow occurrences through records of the group" (fun () ->
      let message =
        "Bad is not strictly positive, because it occurs to the left of an \
         arrow in the definition of Wrap, which occurs in the type of the \
         constructor bad in the definition of Bad"
      in
      rejects
        {|
data Bad : Set
record Wrap : Set
data Bad where
  bad : Wrap → Bad
record Wrap where
  field
    unwrap : Bad → ⊥
|}
        message;
      rejects
        {|
data Bad : Set
record Wrap : Set
record Wrap where
  field
    unwrap : Bad → ⊥
data Bad where
  bad : Wrap → Bad
|}
        message);
  (* Conformance with Decide.Examples in positivity.agda (records 0444 and
     0458): a block is rejected exactly when a negative arc lies on a cycle,
     whatever the order of its declarations. Pinned Agda 2.8.0 gives the
     same answers. *)
  it "should decide mutual blocks as the reachability model" (fun () ->
      let block first second = "mutual\n" ^ first ^ second in
      let d_of_e = "  data D : Set where\n    d : E → D\n" in
      let e_of_d = "  data E : Set where\n    e : (D → ⊥) → E\n" in
      rejects (block d_of_e e_of_d) "not strictly positive";
      rejects (block e_of_d d_of_e) "not strictly positive";
      accepts (block "  data D : Set where\n    d : D → D\n" e_of_d));
  it "should label components as the component specification requires"
    (fun () ->
      (* [Graph.Components] in positivity.agda (decision 0458) assumes that
         two nodes share a label exactly when each reaches the other. Check
         Tarjan's labelling against that on every graph of up to four
         nodes, self-loops included. *)
      for count = 1 to 4 do
        for edges = 0 to (1 lsl (count * count)) - 1 do
          let arc a b = edges land (1 lsl ((a * count) + b)) <> 0 in
          let successors =
            Array.init count (fun a ->
                List.filter (arc a) (List.init count Fun.id))
          in
          let reach = Array.init count (fun a -> Array.init count (arc a)) in
          for a = 0 to count - 1 do
            reach.(a).(a) <- true
          done;
          for k = 0 to count - 1 do
            for a = 0 to count - 1 do
              for b = 0 to count - 1 do
                if reach.(a).(k) && reach.(k).(b) then reach.(a).(b) <- true
              done
            done
          done;
          let component = Positivity.components count successors in
          for a = 0 to count - 1 do
            for b = 0 to count - 1 do
              assert_eq
                ~expected:(reach.(a).(b) && reach.(b).(a))
                (component.(a) = component.(b))
            done
          done
        done
      done);
  it "should follow occurrences through functions of the group" (fun () ->
      rejects {|
data D : Set
F : Set
data D where
  c : (F → ⊥) → D
F = D
|}
        "D is not strictly positive, because it occurs in a clause in the \
         definition of F, which occurs to the left of an arrow in the type of \
         the constructor c in the definition of D";
      rejects
        {|
mutual
  data D : Set where
    c : (F → ⊥) → D
  F : Set
  F = D
|}
        "D is not strictly positive";
      accepts
        {|
mutual
  data U : Set where
    nat : U
    pi : (a : U) → (El a → U) → U
  El : U → Set
  El nat = ℕ
  El (pi a b) = (x : El a) → El (b x)
|});
  it "should keep a group open across a module in its middle" (fun () ->
      rejects
        {|
data D : Set
module M where
  data E : Set where
    e : (D → ⊥) → E
data D where
  d : M.E → D
|}
        "D is not strictly positive";
      rejects
        {|
F : Set
module M where
  data E : Set where
    e : (F → ⊥) → E
F = M.E
|}
        "E is not strictly positive");
  it "should ensure that records are checked like datatypes" (fun () ->
      rejects
        {|
record Bad : Set where
  inductive
  constructor bad
  field
    out : Bad → ℕ
|}
        "Bad is not strictly positive");
  it "should require inductivity of a recursive record" (fun () ->
      rejects
        {|
record Chain : Set where
  field
    next : List Chain
|}
        "Recursive record Chain needs to be declared as either inductive or \
         coinductive";
      rejects
        {|
data Node : Set
record Link : Set
data Node where
  node : Link → Node
record Link where
  field
    target : Node
|}
        "Recursive record Link needs to be declared as either inductive or \
         coinductive";
      accepts
        {|
record Chain : Set where
  inductive
  field
    next : List Chain
record Pair (A B : Set) : Set where
  field
    first : A
    second : B
|});
  it "should read a definition by copatterns through its field functions"
    (fun () ->
      (* Pinned Agda 2.8.0 rejects this module for the same reason. *)
      rejects
        {|
record R : Set₁ where
  field T : Set

mutual
  data D : Set where
    c : R.T r → D

  r : R
  R.T r = D → ℕ
|}
        "D is not strictly positive, because it occurs to the left of an arrow");
  it "should keep the position of a projected record value" (fun () ->
      (* Upstream reads [unbox W] as an elimination of [W], so [D] stays
         strictly positive through [W]'s field, with either notation. *)
      let source field =
        {|
record Box (A : Set₁) : Set₁ where
  field unbox : A
open Box

data D : Set
W : Box Set

data D where
  c : |}
        ^ field ^ {| → D

unbox W = ℕ → D
|}
      in
      accepts (source "unbox W");
      accepts (source "Box.unbox W");
      (* A projected value left of an arrow is still negative. *)
      rejects
        (source "(unbox W → ⊥)")
        "D is not strictly positive, because it occurs in a clause in the \
         definition of W-unbox";
      rejects
        {|
record Box (A : Set₁) : Set₁ where
  field unbox : A
open Box

data D : Set
W : Box Set

data D where
  c : unbox W → D

unbox W = D → ⊥
|}
        "D is not strictly positive, because it occurs to the left of an arrow");
  it "should follow occurrences through every kind of clause" (fun () ->
      (* Literal patterns, a missing absurd case, and an absurd clause of a
         function in the same mutual block. Agda agrees on each. *)
      let through clauses =
        "data D : Set\n" ^ clauses
        ^ "data D where\n  c : (b : Bool) (p : b ≡ true) → H b p → D\n"
      in
      let signature = "H : (b : Bool) → b ≡ true → Set\n" in
      accepts (through (signature ^ "H true refl = List D\n"));
      accepts (through (signature ^ "H true refl = List D\nH false ()\n"));
      rejects
        (through (signature ^ "H true refl = D → ℕ\nH false ()\n"))
        "D is not strictly positive, because it occurs to the left of an arrow \
         in a clause in the definition of H";
      let literal result =
        "data D : Set\nF : ℕ → Set\nF 0 = ℕ\nF _ = " ^ result
        ^ "\ndata D where\n  c : (n : ℕ) → F n → D\n"
      in
      accepts (literal "List D");
      rejects (literal "D → ℕ")
        "D is not strictly positive, because it occurs to the left of an arrow \
         in a clause in the definition of F")
