open Test_support
open Source_cases

let diagnostic body =
  match check body with
  | Error diagnostic -> diagnostic
  | Ok _ -> failf "accepted:\n%s" body

let names_are_declared_once_per_block () =
  rejects {|
f : ℕ
f = 0
f : ℕ
f = 1
|} "duplicate definition of f";
  rejects {|
data D : Set where
  c : D
c : ℕ
c = 0
|}
    "duplicate definition of c";
  (* Nor may a nested block reuse a name that is in scope around it, *)
  rejects {|
f : ℕ
f = g
  where
  g : ℕ
  g = 0
  f : ℕ
  f = 1
|}
    "duplicate definition of f";
  rejects "x : ℕ\nx = 0\nmodule M where\n  x : ℕ\n  x = 1\n"
    "duplicate definition of x";
  (* whatever kind of declaration it is, *)
  rejects "x : ℕ\nx = 0\ndata x : Set where\n" "duplicate definition of x";
  rejects "x : ℕ\nx = 0\ndata D : Set where\n  x : D\n"
    "duplicate definition of x";
  rejects "x : ℕ\nx = 0\nvariable\n  x : ℕ\n" "duplicate definition of x";
  rejects "x : ℕ\nx = 0\npattern x = zero\n" "duplicate definition of x";
  rejects "x : ℕ\nx = 0\nrecord R : Set where\n  field\n    x : ℕ\n"
    "duplicate definition of x";
  rejects "zero : ℕ\nzero = 0\n" "duplicate definition of zero";
  (* and however the name came into scope. *)
  rejects "module M where\n  x : ℕ\n  x = 0\nopen M\nx : ℕ\nx = 1\n"
    "duplicate definition of x";
  (* A name that is only reachable through a module is free, as is one whose
     block has ended. *)
  accepts
    {|
module M where
  x : ℕ
  x = 0
x : ℕ
x = M.x
f : ℕ
f = h
  where
  h : ℕ
  h = 1
h : ℕ
h = 2
|};
  (* A let may shadow a name. *)
  accepts "x : ℕ\nx = 0\ny : ℕ\ny = let x = 1 in x\n";
  (* Datatypes may share a constructor name. *)
  accepts
    {|
data A : Set where
  c : A
data B : Set where
  c : B
a : A
a = c
b : B
b = c
|}

let unbound_and_qualified_names_are_resolved_or_reported () =
  rejects "x : ℕ\nx = y\n" "not in scope: y";
  rejects "x : ℕ\nx = M.y\n" "not in scope: M.y";
  accepts
    {|
module M where
  module N where
    y : ℕ
    y = 3
x : ℕ
x = M.N.y
|};
  rejects {|
module M where
  y : ℕ
  y = 3
x : ℕ
x = y
|} "not in scope: y"

let diagnostics_point_at_the_offending_token () =
  let found = diagnostic "x : ℕ\nx = missing\n" in
  equal_int ~expected:8 found.line;
  equal_int ~expected:5 found.column;
  equal_int ~expected:7 found.length;
  require (found.kind = Check.Typing) "the wrong category";
  require (found.file = None) "a failure in the checked source named a file"

let unsupported_constructs_are_named () =
  rejects "instance\n  f : ℕ → ℕ\n  f x = x\n"
    "instance candidates with explicit";
  rejects "abstract\n  x : ℕ\n  x = 0\n" "unsupported";
  rejects "x : ℕ\nx = \"text\"\n" "unsupported"

let builtins_are_bound_by_the_modules_that_declare_them () =
  (* Literals need NATURAL, which the prelude's import binds. *)
  accepts "x : ℕ\nx = 42\n";
  rejects ~bare:true "data N : Set where\n  z : N\nx : N\nx = 0\n" "NATURAL"

let () =
  describe "session"
    [
      it "should ensure that names are declared once per block"
        names_are_declared_once_per_block;
      it
        "should ensure that unbound and qualified names are resolved or \
         reported"
        unbound_and_qualified_names_are_resolved_or_reported;
      it "should ensure that diagnostics point at the offending token"
        diagnostics_point_at_the_offending_token;
      it "should ensure that unsupported constructs are named"
        unsupported_constructs_are_named;
      it
        "should ensure that builtins are bound by the modules that declare them"
        builtins_are_bound_by_the_modules_that_declare_them;
    ]
