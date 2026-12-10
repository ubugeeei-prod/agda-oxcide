open Test_support
open Source_cases

let nat = {|
data N : Set where
  z : N
  s : N → N
{-# BUILTIN NATURAL N #-}
|}

let bool =
  {|
data B : Set where
  ff tt : B
{-# BUILTIN BOOL B #-}
{-# BUILTIN TRUE tt #-}
{-# BUILTIN FALSE ff #-}
|}

let equality = {|
data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x
|}

let options_restrict_what_is_accepted () =
  accepts ~options:"{-# OPTIONS --safe --without-K #-}\n" "x : ℕ\nx = 0\n";
  rejects ~options:"{-# OPTIONS --safe #-}\n" "postulate\n  A : Set\n"
    "postulates are not allowed with --safe";
  accepts "postulate\n  A : Set\n";
  (* Later options override earlier ones. *)
  accepts ~options:"{-# OPTIONS --without-K --with-K #-}\n"
    "uip : (x : ℕ) (p : x ≡ x) → p ≡ refl\nuip x refl = refl\n"

let options_that_cannot_be_honoured_are_refused () =
  rejects ~options:"{-# OPTIONS --type-in-type #-}\n" "" "unsupported: option";
  rejects ~options:"{-# OPTIONS --cubical #-}\n" "" "unsupported: option";
  rejects ~options:"{-# OPTIONS --prop #-}\n" "" "unsupported: option";
  rejects ~options:"{-# OPTIONS --rewriting #-}\n" "" "unsupported: option";
  (* These change what must be rejected, which is not implemented. *)
  rejects ~options:"{-# OPTIONS --level-universe #-}\n" "" "unsupported: option";
  rejects ~options:"{-# OPTIONS --no-import-sorts #-}\n" ""
    "unsupported: option";
  rejects ~options:"{-# OPTIONS -Werror #-}\n" "" "unsupported: option";
  accepts
    ~options:"{-# OPTIONS --warning=noUserWarning -WnoUnreachableClauses #-}\n"
    ""

let pragmas_that_weaken_checking_are_refused () =
  rejects "{-# TERMINATING #-}\nloop : ℕ → ℕ\nloop n = loop n\n"
    "unsupported: pragma TERMINATING";
  rejects "{-# NON_TERMINATING #-}\nloop : ℕ → ℕ\nloop n = loop n\n"
    "unsupported: pragma NON_TERMINATING";
  rejects
    "{-# NO_POSITIVITY_CHECK #-}\n\
     data Bad : Set where\n\
    \  bad : (Bad → ℕ) → Bad\n"
    "unsupported: pragma NO_POSITIVITY_CHECK";
  rejects "{-# REWRITE x #-}\n" "unsupported: pragma REWRITE";
  (* Pragmas for code generation do not affect checking. *)
  accepts
    "id : ℕ → ℕ\nid n = n\n{-# INLINE id #-}\n{-# COMPILE GHC id = id #-}\n"

let natural_literals_need_a_natural_number_type () =
  accepts ~bare:true (nat ^ equality ^ "a : s (s z) ≡ 2\na = refl\n");
  rejects ~bare:true "data U : Set where\n  u : U\n{-# BUILTIN NATURAL U #-}\n"
    "NATURAL needs exactly two constructors";
  rejects ~bare:true
    "data P : Set where\n  a b : P\n{-# BUILTIN NATURAL P #-}\n"
    "NATURAL needs zero and successor constructors";
  (* The successor must take a number, not something else. *)
  rejects ~bare:true
    "data U : Set where\n\
    \  u : U\n\
     data W : Set where\n\
    \  z : W\n\
    \  s : U → W\n\
     {-# BUILTIN NATURAL W #-}\n"
    "NATURAL needs zero and successor constructors";
  rejects ~bare:true "{-# BUILTIN NATURAL Missing #-}\n" "expected a datatype"

let an_arithmetic_builtin_must_satisfy_its_equations () =
  let plus = "_+_ : N → N → N\nz + n = n\ns m + n = s (m + n)\n" in
  accepts ~bare:true
    (nat ^ equality ^ plus
   ^ "{-# BUILTIN NATPLUS _+_ #-}\na : (20 + 22) ≡ 42\na = refl\n");
  (* Any other function would make literals compute differently from clauses. *)
  rejects ~bare:true
    (nat ^ "bad : N → N → N\nbad m n = z\n{-# BUILTIN NATPLUS bad #-}\n")
    "does not satisfy the defining equations";
  rejects ~bare:true
    (nat
   ^ "bad : N → N → N\n\
      bad z n = n\n\
      bad (s m) n = bad m n\n\
      {-# BUILTIN NATPLUS bad #-}\n")
    "does not satisfy the defining equations";
  rejects ~bare:true
    (nat ^ "one : N → N\none n = n\n{-# BUILTIN NATPLUS one #-}\n")
    "does not have the type of the builtin";
  rejects ~bare:true
    (nat ^ plus ^ "{-# BUILTIN NATPLUS _+_ #-}\n{-# BUILTIN NATTIMES _+_ #-}\n")
    "does not satisfy the defining equations";
  rejects ~bare:true
    (nat
   ^ "_*_ : N → N → N\nz * n = z\ns m * n = n\n{-# BUILTIN NATTIMES _*_ #-}\n")
    "needs the builtin NATPLUS first";
  rejects ~bare:true
    ("data N : Set where\n  z : N\n  s : N → N\n" ^ plus
   ^ "{-# BUILTIN NATPLUS _+_ #-}\n")
    "needs the builtin NATURAL first"

let division_helpers_are_verified_like_the_other_builtins () =
  let div =
    "div-helper : N → N → N → N → N\n\
     div-helper k m z j = k\n\
     div-helper k m (s n) z = div-helper (s k) m n m\n\
     div-helper k m (s n) (s j) = div-helper k m n j\n"
  in
  accepts ~bare:true
    (nat ^ equality ^ div
   ^ "{-# BUILTIN NATDIVSUCAUX div-helper #-}\n\
      a : div-helper 0 2 17 2 ≡ 5\n\
      a = refl\n");
  (* A function that ignores its arguments would disagree with the kernel's
     division on literals. *)
  rejects ~bare:true
    (nat
   ^ "bad : N → N → N → N → N\n\
      bad k m n j = z\n\
      {-# BUILTIN NATDIVSUCAUX bad #-}\n")
    "does not satisfy the defining equations";
  rejects ~bare:true
    (nat ^ div ^ "{-# BUILTIN NATMODSUCAUX div-helper #-}\n")
    "does not satisfy the defining equations";
  rejects ~bare:true
    (nat ^ "two : N → N → N\ntwo m n = n\n{-# BUILTIN NATDIVSUCAUX two #-}\n")
    "does not have the type of the builtin"

let comparisons_need_the_booleans () =
  let equal =
    "_==_ : N → N → B\nz == z = tt\ns m == s n = m == n\n_ == _ = ff\n"
  in
  accepts ~bare:true
    (nat ^ bool ^ equality ^ equal
   ^ "{-# BUILTIN NATEQUALS _==_ #-}\n\
      a : (7 == 7) ≡ tt\n\
      a = refl\n\
      b : (7 == 8) ≡ ff\n\
      b = refl\n");
  rejects ~bare:true
    (nat ^ bool ^ equal ^ "{-# BUILTIN NATLESS _==_ #-}\n")
    "does not satisfy the defining equations";
  rejects ~bare:true "data B : Set where\n  a b c : B\n{-# BUILTIN BOOL B #-}\n"
    "BOOL needs exactly two constant constructors";
  rejects ~bare:true
    "data B : Set where\n\
    \  ff tt : B\n\
     {-# BUILTIN BOOL B #-}\n\
     {-# BUILTIN TRUE tt #-}\n\
     {-# BUILTIN FALSE tt #-}\n"
    "TRUE and FALSE need different constructors";
  rejects ~bare:true
    "data B : Set where\n\
    \  ff tt : B\n\
     data C : Set where\n\
    \  c : C\n\
     {-# BUILTIN BOOL B #-}\n\
     {-# BUILTIN TRUE c #-}\n"
    "TRUE needs a constructor of BOOL"

let malformed_and_unknown_pragmas_are_errors () =
  rejects "{-# BUILTIN FROBNICATE ℕ #-}\n" "unsupported: builtin FROBNICATE";
  rejects "{-# FROBNICATE #-}\n" "unsupported: pragma FROBNICATE";
  rejects "{-# #-}\n" "empty pragma"

let () =
  describe "pragmas"
    [
      it "should ensure that options restrict what is accepted"
        options_restrict_what_is_accepted;
      it "should ensure that options that cannot be honoured are refused"
        options_that_cannot_be_honoured_are_refused;
      it "should ensure that pragmas that weaken checking are refused"
        pragmas_that_weaken_checking_are_refused;
      it "should ensure that natural literals need a natural number type"
        natural_literals_need_a_natural_number_type;
      it "should ensure that an arithmetic builtin must satisfy its equations"
        an_arithmetic_builtin_must_satisfy_its_equations;
      it
        "should ensure that division helpers are verified like the other \
         builtins"
        division_helpers_are_verified_like_the_other_builtins;
      it "should ensure that comparisons need the booleans"
        comparisons_need_the_booleans;
      it "should ensure that malformed and unknown pragmas are errors"
        malformed_and_unknown_pragmas_are_errors;
    ]
