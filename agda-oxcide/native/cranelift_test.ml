open Test_support

let equal_word ~expected actual =
  require
    (actual = Int64.of_int expected)
    (Printf.sprintf "expected %d, got %Ld" expected actual)

let constant number =
  let module_ = Cranelift.create () in
  let entry = Cranelift.declare module_ ~parameters:0 in
  let block, _ = Cranelift.block entry ~parameters:0 in
  Cranelift.return block (Cranelift.iconst block number);
  (module_, entry)

let constants_execute_as_native_code () =
  List.iter
    (fun number ->
      let module_, entry = constant number in
      equal_word ~expected:number (Cranelift.run module_ ~entry))
    [ 0; 42; -1; min_int; max_int ]

let declared_functions_receive_runtime_arguments () =
  let module_ = Cranelift.create () in
  let add = Cranelift.declare module_ ~parameters:2 in
  let entry = Cranelift.declare module_ ~parameters:0 in
  let body, arguments = Cranelift.block add ~parameters:2 in
  Cranelift.return body
    (Cranelift.binary body Cranelift.Add arguments.(0) arguments.(1));
  let body, _ = Cranelift.block entry ~parameters:0 in
  let left = Cranelift.iconst body 19 in
  let right = Cranelift.iconst body 23 in
  Cranelift.return body (Cranelift.call body add [| left; right |]);
  equal_word ~expected:42 (Cranelift.run module_ ~entry)

let branches_pass_values_through_block_parameters () =
  List.iter
    (fun condition ->
      let module_ = Cranelift.create () in
      let entry = Cranelift.declare module_ ~parameters:0 in
      let first, _ = Cranelift.block entry ~parameters:0 in
      let yes, _ = Cranelift.block entry ~parameters:0 in
      let no, _ = Cranelift.block entry ~parameters:0 in
      let merge, parameters = Cranelift.block entry ~parameters:1 in
      Cranelift.branch first (Cranelift.iconst first condition) ~yes ~no;
      Cranelift.jump yes merge [| Cranelift.iconst yes 42 |];
      Cranelift.jump no merge [| Cranelift.iconst no 17 |];
      Cranelift.return merge parameters.(0);
      equal_word
        ~expected:(if condition = 0 then 17 else 42)
        (Cranelift.run module_ ~entry))
    [ 0; 1; -1 ]

let comparisons_preserve_signed_and_unsigned_order () =
  List.iter
    (fun (condition, expected) ->
      let module_ = Cranelift.create () in
      let entry = Cranelift.declare module_ ~parameters:0 in
      let body, _ = Cranelift.block entry ~parameters:0 in
      let left = Cranelift.iconst body (-1) in
      let right = Cranelift.iconst body 1 in
      Cranelift.return body (Cranelift.compare body condition left right);
      equal_word ~expected (Cranelift.run module_ ~entry))
    [
      (Cranelift.Equal, 0);
      (Cranelift.Not_equal, 1);
      (Cranelift.Signed_less, 1);
      (Cranelift.Unsigned_less, 0);
    ]

let integer_operations_use_machine_word_semantics () =
  List.iter
    (fun (operation, expected) ->
      let module_ = Cranelift.create () in
      let entry = Cranelift.declare module_ ~parameters:0 in
      let body, _ = Cranelift.block entry ~parameters:0 in
      let left = Cranelift.iconst body 13 in
      let right = Cranelift.iconst body 5 in
      Cranelift.return body (Cranelift.binary body operation left right);
      equal_word ~expected (Cranelift.run module_ ~entry))
    [
      (Cranelift.Add, 18);
      (Cranelift.Sub, 8);
      (Cranelift.Mul, 65);
      (Cranelift.And, 5);
      (Cranelift.Or, 13);
      (Cranelift.Xor, 8);
    ];
  let module_ = Cranelift.create () in
  let entry = Cranelift.declare module_ ~parameters:0 in
  let body, _ = Cranelift.block entry ~parameters:0 in
  let max = Cranelift.iconst body max_int in
  let doubled = Cranelift.binary body Cranelift.Add max max in
  let two = Cranelift.iconst body 2 in
  Cranelift.return body (Cranelift.binary body Cranelift.Add doubled two);
  require
    (Cranelift.run module_ ~entry = Int64.min_int)
    "I64 overflow lost wraparound"

let object_output_is_a_host_object_not_ir_text () =
  let module_, entry = constant 42 in
  let bytes = Cranelift.object_code module_ ~entry in
  require (String.length bytes > 64) "object output is empty";
  let magic = String.sub bytes 0 4 in
  require
    (magic = "\127ELF" || magic = "\207\250\237\254")
    "output is neither ELF64 nor Mach-O64";
  equal_word ~expected:42 (Cranelift.run module_ ~entry)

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
      write object_path (Cranelift.object_code module_ ~entry);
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
  raises ~expected:"Cranelift.Error"
    ~matches:(function Cranelift.Error _ -> true | _ -> false)
    action

let owners_arity_and_termination_are_checked () =
  let module_, entry = constant 42 in
  let foreign, other = constant 17 in
  errors (fun () -> ignore (Cranelift.run foreign ~entry));
  let incomplete = Cranelift.declare module_ ~parameters:0 in
  let body, _ = Cranelift.block incomplete ~parameters:0 in
  errors (fun () -> ignore (Cranelift.run module_ ~entry));
  errors (fun () -> ignore (Cranelift.call body other [||]));
  errors (fun () ->
      ignore (Cranelift.call body entry [| Cranelift.iconst body 0 |]));
  Cranelift.return body (Cranelift.iconst body 0);
  errors (fun () -> ignore (Cranelift.iconst body 1))

let resource_limits_fail_before_growing_the_buffer () =
  invalid_argument (fun () -> ignore (Cranelift.create ~max_words:3 ()));
  let module_ = Cranelift.create ~max_words:10 () in
  let entry = Cranelift.declare module_ ~parameters:0 in
  let body, _ = Cranelift.block entry ~parameters:0 in
  errors (fun () -> ignore (Cranelift.iconst body 42));
  errors (fun () -> ignore (Cranelift.run module_ ~entry))

let verifier_rejects_non_dominating_values () =
  let module_ = Cranelift.create () in
  let entry = Cranelift.declare module_ ~parameters:0 in
  let first, _ = Cranelift.block entry ~parameters:0 in
  let yes, _ = Cranelift.block entry ~parameters:0 in
  let no, _ = Cranelift.block entry ~parameters:0 in
  Cranelift.branch first (Cranelift.iconst first 1) ~yes ~no;
  let only_yes = Cranelift.iconst yes 42 in
  Cranelift.return yes only_yes;
  Cranelift.return no only_yes;
  errors (fun () -> ignore (Cranelift.run module_ ~entry))

let independent_domains_own_their_jit_memory () =
  let jobs =
    Parallel.map ~max_workers:4
      (fun offset ->
        let module_, entry = constant (offset + 40) in
        Cranelift.run module_ ~entry)
      [ 0; 1; 2; 3 ]
  in
  List.iteri (fun offset value -> equal_word ~expected:(offset + 40) value) jobs

let () =
  describe "cranelift"
    [
      it "should ensure that constants execute as native code"
        constants_execute_as_native_code;
      it "should ensure that declared functions receive runtime arguments"
        declared_functions_receive_runtime_arguments;
      it "should ensure that branches pass values through block parameters"
        branches_pass_values_through_block_parameters;
      it "should ensure that comparisons retain signed and unsigned order"
        comparisons_preserve_signed_and_unsigned_order;
      it "should ensure that integer operations use machine-word semantics"
        integer_operations_use_machine_word_semantics;
      it "should ensure that object output is a host object"
        object_output_is_a_host_object_not_ir_text;
      it
        "should ensure that emitted objects link and execute without the \
         adapter"
        emitted_objects_link_and_execute_without_the_adapter;
      it "should ensure that owners, arity, and termination are checked"
        owners_arity_and_termination_are_checked;
      it "should ensure that resource limits precede buffer growth"
        resource_limits_fail_before_growing_the_buffer;
      it "should ensure that the verifier rejects non-dominating values"
        verifier_rejects_non_dominating_values;
      it "should ensure that independent domains own their JIT memory"
        independent_domains_own_their_jit_memory;
    ]
