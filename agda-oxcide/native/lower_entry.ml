type refusal = Unsupported of string | Resource_limit

exception Refused of refusal

let unsupported message = raise_notrace (Refused (Unsupported message))

let definition checked id =
  if id < Check.Hir.first_definition || id >= Check.Hir.global_count checked
  then unsupported "global outside the checked HIR";
  Check.Hir.definition checked id

let earlier ~owner id =
  if id >= owner then unsupported "reference must precede its caller"

type t = { program : Cranelift.t; entry : Cranelift.func }

let create () =
  let program = Cranelift.create ~max_words:8_192 () in
  let entry = Cranelift.declare program ~parameters:0 in
  let block, _ = Cranelift.block entry ~parameters:0 in
  ({ program; entry }, block)

let backend operation native =
  try Ok (operation native.program ~entry:native.entry)
  with Cranelift.Error message -> Error message

let run native = backend Cranelift.run native
let object_code native = backend Cranelift.object_code native
let dump native = backend Cranelift.dump native
