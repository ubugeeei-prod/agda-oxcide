open Test_support

let equal_word ~expected actual =
  require
    (actual = Int64.of_int expected)
    (Printf.sprintf "expected %d, got %Ld" expected actual)

let constant number =
  let module_ = Clif.create () in
  let entry = Clif.declare module_ ~parameters:0 in
  let block, _ = Clif.block entry ~parameters:0 in
  Clif.return block (Clif.iconst block number);
  (module_, entry)

let constants_execute_as_native_code () =
  List.iter
    (fun number ->
      let module_, entry = constant number in
      equal_word ~expected:number (Clif.run module_ ~entry))
    [ 0; 42; -1; min_int; max_int ]

let declared_functions_receive_runtime_arguments () =
  let module_ = Clif.create () in
  let add = Clif.declare module_ ~parameters:2 in
  let entry = Clif.declare module_ ~parameters:0 in
  let body, arguments = Clif.block add ~parameters:2 in
  Clif.return body (Clif.binary body Clif.Add arguments.(0) arguments.(1));
  let body, _ = Clif.block entry ~parameters:0 in
  let left = Clif.iconst body 19 in
  let right = Clif.iconst body 23 in
  Clif.return body (Clif.call body add [| left; right |]);
  equal_word ~expected:42 (Clif.run module_ ~entry)

let branches_pass_values_through_block_parameters () =
  List.iter
    (fun condition ->
      let module_ = Clif.create () in
      let entry = Clif.declare module_ ~parameters:0 in
      let first, _ = Clif.block entry ~parameters:0 in
      let yes, _ = Clif.block entry ~parameters:0 in
      let no, _ = Clif.block entry ~parameters:0 in
      let merge, parameters = Clif.block entry ~parameters:1 in
      Clif.branch first (Clif.iconst first condition) ~yes ~no;
      Clif.jump yes merge [| Clif.iconst yes 42 |];
      Clif.jump no merge [| Clif.iconst no 17 |];
      Clif.return merge parameters.(0);
      equal_word
        ~expected:(if condition = 0 then 17 else 42)
        (Clif.run module_ ~entry))
    [ 0; 1; -1 ]

let comparisons_preserve_signed_and_unsigned_order () =
  List.iter
    (fun (condition, expected) ->
      let module_ = Clif.create () in
      let entry = Clif.declare module_ ~parameters:0 in
      let body, _ = Clif.block entry ~parameters:0 in
      let left = Clif.iconst body (-1) in
      let right = Clif.iconst body 1 in
      Clif.return body (Clif.compare body condition left right);
      equal_word ~expected (Clif.run module_ ~entry))
    [
      (Clif.Equal, 0);
      (Clif.Not_equal, 1);
      (Clif.Signed_less, 1);
      (Clif.Unsigned_less, 0);
    ]

let integer_operations_use_machine_word_semantics () =
  List.iter
    (fun (operation, expected) ->
      let module_ = Clif.create () in
      let entry = Clif.declare module_ ~parameters:0 in
      let body, _ = Clif.block entry ~parameters:0 in
      let left = Clif.iconst body 13 in
      let right = Clif.iconst body 5 in
      Clif.return body (Clif.binary body operation left right);
      equal_word ~expected (Clif.run module_ ~entry))
    [
      (Clif.Add, 18);
      (Clif.Sub, 8);
      (Clif.Mul, 65);
      (Clif.And, 5);
      (Clif.Or, 13);
      (Clif.Xor, 8);
    ];
  let module_ = Clif.create () in
  let entry = Clif.declare module_ ~parameters:0 in
  let body, _ = Clif.block entry ~parameters:0 in
  let max = Clif.iconst body max_int in
  let doubled = Clif.binary body Clif.Add max max in
  let two = Clif.iconst body 2 in
  Clif.return body (Clif.binary body Clif.Add doubled two);
  require
    (Clif.run module_ ~entry = Int64.min_int)
    "I64 overflow lost wraparound"

let object_output_is_a_host_object_not_ir_text () =
  let module_, entry = constant 42 in
  let bytes = Clif.object_code module_ ~entry in
  require (String.length bytes > 64) "object output is empty";
  let magic = String.sub bytes 0 4 in
  require
    (magic = "\127ELF" || magic = "\207\250\237\254")
    "output is neither ELF64 nor Mach-O64";
  equal_word ~expected:42 (Clif.run module_ ~entry)

let emitted_objects_link_and_execute_without_the_adapter () =
  Exec.with_directory (fun directory ->
      let object_path = Filename.concat directory "module.o" in
      let source_path = Filename.concat directory "main.c" in
      let executable = Filename.concat directory "program" in
      let module_, entry = constant 42 in
      let write path text =
        Out_channel.with_open_bin path (fun channel ->
            output_string channel text)
      in
      write object_path (Clif.object_code module_ ~entry);
      write source_path
        "#include <stdint.h>\n\
         extern int64_t agx_entry(void);\n\
         int main(void) { return agx_entry() == 42 ? 0 : 1; }\n";
      let linked =
        Exec.run [ "cc"; source_path; object_path; "-o"; executable ]
      in
      require (linked.status = Exec.Exited 0) linked.stderr;
      let ran = Exec.run [ executable ] in
      require (ran.status = Exec.Exited 0) ran.stderr)

let errors action =
  raises ~expected:"Clif.Error"
    ~matches:(function Clif.Error _ -> true | _ -> false)
    action

let owners_arity_and_termination_are_checked () =
  let module_, entry = constant 42 in
  let foreign, other = constant 17 in
  errors (fun () -> ignore (Clif.run foreign ~entry));
  let incomplete = Clif.declare module_ ~parameters:0 in
  let body, _ = Clif.block incomplete ~parameters:0 in
  errors (fun () -> ignore (Clif.run module_ ~entry));
  errors (fun () -> ignore (Clif.call body other [||]));
  errors (fun () -> ignore (Clif.call body entry [| Clif.iconst body 0 |]));
  Clif.return body (Clif.iconst body 0);
  errors (fun () -> ignore (Clif.iconst body 1))

let resource_limits_fail_before_growing_the_buffer () =
  invalid_argument (fun () -> ignore (Clif.create ~max_words:3 ()));
  let module_ = Clif.create ~max_words:10 () in
  let entry = Clif.declare module_ ~parameters:0 in
  let body, _ = Clif.block entry ~parameters:0 in
  errors (fun () -> ignore (Clif.iconst body 42));
  errors (fun () -> ignore (Clif.run module_ ~entry))

let verifier_rejects_non_dominating_values () =
  let module_ = Clif.create () in
  let entry = Clif.declare module_ ~parameters:0 in
  let first, _ = Clif.block entry ~parameters:0 in
  let yes, _ = Clif.block entry ~parameters:0 in
  let no, _ = Clif.block entry ~parameters:0 in
  Clif.branch first (Clif.iconst first 1) ~yes ~no;
  let only_yes = Clif.iconst yes 42 in
  Clif.return yes only_yes;
  Clif.return no only_yes;
  errors (fun () -> ignore (Clif.run module_ ~entry))

let independent_domains_own_their_jit_memory () =
  let jobs =
    Parallel.map ~max_workers:4
      (fun offset ->
        let module_, entry = constant (offset + 40) in
        Clif.run module_ ~entry)
      [ 0; 1; 2; 3 ]
  in
  List.iteri (fun offset value -> equal_word ~expected:(offset + 40) value) jobs

let () =
  run "clif"
    [
      case "constants execute as native code" constants_execute_as_native_code;
      case "declared functions receive runtime arguments"
        declared_functions_receive_runtime_arguments;
      case "branches pass values through block parameters"
        branches_pass_values_through_block_parameters;
      case "comparisons retain signed and unsigned order"
        comparisons_preserve_signed_and_unsigned_order;
      case "integer operations use machine-word semantics"
        integer_operations_use_machine_word_semantics;
      case "object output is a host object"
        object_output_is_a_host_object_not_ir_text;
      case "emitted objects link and execute without the adapter"
        emitted_objects_link_and_execute_without_the_adapter;
      case "owners, arity, and termination are checked"
        owners_arity_and_termination_are_checked;
      case "resource limits precede buffer growth"
        resource_limits_fail_before_growing_the_buffer;
      case "the verifier rejects non-dominating values"
        verifier_rejects_non_dominating_values;
      case "independent domains own their JIT memory"
        independent_domains_own_their_jit_memory;
    ]
