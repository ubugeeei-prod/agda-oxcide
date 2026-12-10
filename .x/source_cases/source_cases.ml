(* Agda sources as test cases: a source either checks or is rejected for a
   stated reason. Used by the processor's module tests. *)

let prelude =
  "open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)\n\
   open import Agda.Builtin.Bool using (Bool; true; false)\n\
   open import Agda.Builtin.Equality using (_≡_; refl)\n\
   open import Agda.Builtin.List using (List; []; _∷_)\n\
   data ⊥ : Set where\n"

let contains text fragment =
  let size = String.length fragment in
  let rec search position =
    position + size <= String.length text
    && (String.sub text position size = fragment || search (position + 1))
  in
  search 0

(* [bare] checks the body alone; otherwise it follows a module header and the
   prelude. [modules] are importable by name. *)
let check ?(options = "") ?(modules = []) ?(bare = false) body =
  let load name =
    match List.assoc_opt name modules with
    | Some text -> Check.Loaded (name ^ ".agda", Source.of_string text)
    | None -> Check.Missing
  in
  let text =
    if bare then options ^ body
    else options ^ "module test where\n" ^ prelude ^ body
  in
  match Check.run ~load (Source.of_string text) with
  | Ok checked -> Ok (Check.declarations checked)
  | Error diagnostic -> Error diagnostic

let accepts ?options ?modules ?bare body =
  match check ?options ?modules ?bare body with
  | Ok _ -> ()
  | Error (diagnostic : Check.diagnostic) ->
      Test.failf "rejected at %d:%d: %s\n%s" diagnostic.line diagnostic.column
        diagnostic.message body

let rejects ?options ?modules ?bare body fragment =
  match check ?options ?modules ?bare body with
  | Ok _ -> Test.failf "accepted:\n%s" body
  | Error (diagnostic : Check.diagnostic) ->
      Test.require
        (contains diagnostic.message fragment)
        (Printf.sprintf "expected %S in the message %S" fragment
           diagnostic.message)

let definitions ?options ?modules ?bare body =
  match check ?options ?modules ?bare body with
  | Ok count -> count
  | Error (diagnostic : Check.diagnostic) ->
      Test.failf "rejected: %s\n%s" diagnostic.message body
