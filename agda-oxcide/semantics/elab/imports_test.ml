open Test_support
open Source_cases

let lib =
  ( "Lib",
    {|module Lib where
data Colour : Set where
  red green blue : Colour
infixr 5 _then_
_then_ : Colour → Colour → Colour
red then c = c
c then _ = c
module Inner where
  favourite : Colour
  favourite = blue
private
  secret : Colour
  secret = red
|}
  )

let modules = [ lib ]

let an_import_alone_gives_qualified_names () =
  accepts ~modules "import Lib\nc : Lib.Colour\nc = Lib.red\n";
  rejects ~modules "import Lib\nc : Colour\nc = red\n" "not in scope: Colour";
  accepts ~modules "import Lib as L\nc : L.Colour\nc = L.Inner.favourite\n";
  rejects ~modules "import Lib as L\nc : Lib.Colour\nc = Lib.red\n"
    "not in scope"

let opening_brings_names_and_fixities_into_scope () =
  accepts ~modules
    {|
open import Lib
c : Colour
c = red then green then blue
same : c ≡ green
same = refl
d : Colour
d = Inner.favourite
|}

let using_hiding_and_renaming_filter_the_names () =
  accepts ~modules "open import Lib using (Colour; red)\nc : Colour\nc = red\n";
  rejects ~modules
    "open import Lib using (Colour; red)\nc : Colour\nc = green\n"
    "not in scope: green";
  accepts ~modules "open import Lib hiding (red)\nc : Colour\nc = green\n";
  rejects ~modules "open import Lib hiding (red)\nc : Colour\nc = red\n"
    "not in scope: red";
  accepts ~modules
    "open import Lib renaming (red to rouge)\n\
     c : Colour\n\
     c = rouge then green\n";
  rejects ~modules
    "open import Lib renaming (red to rouge)\nc : Colour\nc = red\n"
    "not in scope: red";
  accepts ~modules
    "open import Lib using (Colour) renaming (blue to bleu)\n\
     c : Colour\n\
     c = bleu\n";
  accepts ~modules
    "open import Lib using (module Inner)\n\
     open Inner\n\
     c : Lib.Colour\n\
     c = favourite\n"

let hiding_a_name_hides_its_module_too () =
  let record =
    ( "Rec",
      "module Rec where\n\
       open import Agda.Builtin.Nat renaming (Nat to ℕ)\n\
       record R : Set where\n\
      \  field\n\
      \    n : ℕ\n" )
  in
  let modules = [ record ] in
  (* The module alone can be hidden; the name stays. *)
  accepts ~modules "open import Rec hiding (module R)\nx : Set\nx = R\n";
  rejects ~modules "open import Rec hiding (module R)\nx : R → ℕ\nx = R.n\n"
    "not in scope: R.n";
  (* Hiding the name hides both. *)
  rejects ~modules "open import Rec hiding (R)\nx : Set\nx = R\n"
    "not in scope: R";
  rejects ~modules "open import Rec hiding (R)\nx : Rec.R → ℕ\nx = R.n\n"
    "not in scope: R.n"

let directives_must_name_exported_things () =
  rejects ~modules "open import Lib using (purple)\n"
    "the module does not export purple";
  rejects ~modules "open import Lib hiding (purple)\n"
    "the module does not export purple";
  rejects ~modules "open import Lib renaming (purple to violet)\n"
    "the module does not export purple";
  rejects ~modules "open import Lib using (module Outer)\n"
    "the module does not export the module Outer";
  (* Private names are not exported. *)
  rejects ~modules "open import Lib using (secret)\n"
    "the module does not export secret";
  rejects ~modules "open import Lib\nc : Colour\nc = secret\n"
    "not in scope: secret"

let public_openings_are_exported_again () =
  let reexport =
    ("Again", "module Again where\nopen import Lib using (Colour; red) public\n")
  in
  let quiet =
    ("Quiet", "module Quiet where\nopen import Lib using (Colour; red)\n")
  in
  accepts ~modules:[ lib; reexport ] "open import Again\nc : Colour\nc = red\n";
  rejects ~modules:[ lib; quiet ] "open import Quiet\nc : Colour\nc = red\n"
    "not in scope: Colour"

let modules_are_found_checked_once_and_acyclic () =
  rejects "open import Nowhere\n" "module not found: Nowhere";
  rejects
    ~modules:
      [
        ("A", "module A where\nopen import B\n");
        ("B", "module B where\nopen import A\n");
      ]
    "open import A\n" "cyclic module dependency";
  (* An error in an imported module is an error of the import. *)
  rejects
    ~modules:[ ("Broken", "module Broken where\nx : Set\nx = Set\n") ]
    "open import Broken\n" "!=<";
  (* A module reached twice is the same module. *)
  accepts
    ~modules:
      [
        lib;
        ("Left", "module Left where\nopen import Lib public\n");
        ("Right", "module Right where\nopen import Lib public\n");
      ]
    "open import Left\nopen import Right\nc : Colour\nc = red\n"

let a_name_takes_the_module_of_its_name_along () =
  let lib =
    ( "Rec",
      {|module Rec where
open import Agda.Builtin.Nat using () renaming (Nat to ℕ)
record R : Set where
  field
    n : ℕ
module Only where
  x : ℕ
  x = 1
|}
    )
  in
  let modules = [ lib ] in
  accepts ~modules "open import Rec using (R)\nf : R → ℕ\nf r = R.n r\n";
  accepts ~modules "open import Rec renaming (R to S)\nf : S → ℕ\nf r = S.n r\n";
  accepts ~modules
    "open import Rec using () renaming (R to S)\nf : S → ℕ\nf r = S.n r\n";
  (* Under its old name the module is gone. *)
  rejects ~modules "open import Rec renaming (R to S)\nf : S → ℕ\nf r = R.n r\n"
    "not in scope: R.n";
  (* [module R] is the module without the name, *)
  rejects ~modules
    "open import Rec using (module R)\ng : R\ng = record { n = 1 }\n"
    "not in scope: R";
  (* and a module is not a name. *)
  rejects ~modules "open import Rec using (Only)\n"
    "the module does not export Only"

let modules_of_one_name_are_looked_up_together () =
  let named =
    ( "Named",
      {|module Named where
open import Agda.Builtin.Nat using () renaming (Nat to ℕ)
data R : Set where
  mk : R
val : ℕ
val = 1
module Inner where
  deep : ℕ
  deep = 2
|}
    )
  in
  let other =
    ( "Other",
      {|module Other where
open import Agda.Builtin.Nat using () renaming (Nat to ℕ)
val : ℕ
val = 5
only : ℕ
only = 7
|}
    )
  in
  (* A file imported under the name of a datatype it declares: the name
     reaches into the file and into the datatype's own module. *)
  accepts ~modules:[ named ]
    {|
open import Named as R hiding (val)
a : R.val ≡ 1
a = refl
b : R
b = R.mk
c : R.Inner.deep ≡ 2
c = refl
|};
  (* Two files under one name: what only one of them has is found, *)
  accepts ~modules:[ named; other ]
    "import Named as M\n\
     import Other as M\n\
     a : ℕ\n\
     a = M.only\n\
     c : M.R\n\
     c = M.mk\n";
  (* what both have is not. *)
  rejects ~modules:[ named; other ]
    "import Named as M\nimport Other as M\nb : ℕ\nb = M.val\n"
    "not in scope: M.val";
  (* The same file twice is one module. *)
  accepts ~modules:[ named ]
    "import Named as M\nimport Named as M\na : ℕ\na = M.val\n"

let () =
  run "imports"
    [
      case "an import alone gives qualified names"
        an_import_alone_gives_qualified_names;
      case "opening brings names and fixities into scope"
        opening_brings_names_and_fixities_into_scope;
      case "using, hiding, and renaming filter the names"
        using_hiding_and_renaming_filter_the_names;
      case "hiding a name hides its module too"
        hiding_a_name_hides_its_module_too;
      case "directives must name exported things"
        directives_must_name_exported_things;
      case "public openings are exported again"
        public_openings_are_exported_again;
      case "a name takes the module of its name along"
        a_name_takes_the_module_of_its_name_along;
      case "modules of one name are looked up together"
        modules_of_one_name_are_looked_up_together;
      case "modules are found, checked once, and acyclic"
        modules_are_found_checked_once_and_acyclic;
    ]
