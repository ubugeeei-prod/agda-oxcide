let describe, require, raises = Test.(describe, require, raises)
let equal_string, invalid_argument = Test.(equal_string, invalid_argument)

let () =
  describe "cranelift" @@ fun it ->
  let equal_word ~expected actual =
    require
      (actual = Int64.of_int expected)
      (Printf.sprintf "expected %d, got %Ld" expected actual)
  in

  let constant number =
    let module_ = Cranelift.create () in
    let entry = Cranelift.declare module_ ~parameters:0 in
    let block, _ = Cranelift.block entry ~parameters:0 in
    Cranelift.return block (Cranelift.iconst block number);
    (module_, entry)
  in

  let errors action =
    raises ~expected:"Cranelift.Error"
      ~matches:(function Cranelift.Error _ -> true | _ -> false)
      action
  in
  it "should ensure that constants execute as native code" (fun () ->
      List.iter
        (fun number ->
          let module_, entry = constant number in
          equal_word ~expected:number (Cranelift.run module_ ~entry))
        [ 0; 42; -1; min_int; max_int ]);
  it "should ensure that declared functions receive runtime arguments"
    (fun () ->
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
      equal_word ~expected:42 (Cranelift.run module_ ~entry));
  it "should ensure that branches pass values through block parameters"
    (fun () ->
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
        [ 0; 1; -1 ]);
  it "should ensure that comparisons retain signed and unsigned order"
    (fun () ->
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
        ]);
  it "should ensure that integer operations use machine-word semantics"
    (fun () ->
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
        "I64 overflow lost wraparound");
  it "should ensure that object output is a host object" (fun () ->
      let module_, entry = constant 42 in
      let bytes = Cranelift.object_code module_ ~entry in
      require (String.length bytes > 64) "object output is empty";
      let magic = String.sub bytes 0 4 in
      require
        (magic = "\127ELF" || magic = "\207\250\237\254")
        "output is neither ELF64 nor Mach-O64";
      equal_word ~expected:42 (Cranelift.run module_ ~entry));
  it "should ensure that emitted objects link and execute without the adapter"
    (fun () ->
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
          require (ran.status = Exec.Exited 0) ran.stderr));
  it "should snapshot verified SSA, branch arguments, and calls in CLIF"
    (fun () ->
      let module_ = Cranelift.create () in
      let add = Cranelift.declare module_ ~parameters:2 in
      let entry = Cranelift.declare module_ ~parameters:0 in
      let body, args = Cranelift.block add ~parameters:2 in
      Cranelift.return body
        (Cranelift.binary body Cranelift.Add args.(0) args.(1));
      let first, _ = Cranelift.block entry ~parameters:0 in
      let yes, _ = Cranelift.block entry ~parameters:0 in
      let no, _ = Cranelift.block entry ~parameters:0 in
      let merge, args = Cranelift.block entry ~parameters:1 in
      let zero = Cranelift.iconst first 0 in
      let one = Cranelift.iconst first 1 in
      let condition = Cranelift.compare first Cranelift.Signed_less zero one in
      Cranelift.branch first condition ~yes ~no;
      Cranelift.jump yes merge [| Cranelift.iconst yes 40 |];
      Cranelift.jump no merge [| Cranelift.iconst no 17 |];
      let two = Cranelift.iconst merge 2 in
      Cranelift.return merge (Cranelift.call merge add [| args.(0); two |]);
      let snapshot = Cranelift.dump module_ ~entry in
      equal_word ~expected:42 (Cranelift.run module_ ~entry);
      equal_string ~expected:snapshot (Cranelift.dump module_ ~entry);
      let host = Exec.run [ "uname"; "-sm" ] in
      require (host.status = Exec.Exited 0) host.stderr;
      let file =
        match String.trim host.stdout with
        | "Darwin arm64" | "Darwin aarch64" -> "clif_apple_aarch64.snap"
        | "Darwin x86_64" | "Linux x86_64" | "Linux aarch64" | "Linux arm64" ->
            "clif_system_v.snap"
        | host -> failwith ("unsupported CLIF snapshot host " ^ host)
      in
      let file = ".snap/" ^ file in
      Snap.check ~file ~path:("agda-oxcide/native/" ^ file) snapshot);
  it "should detect a changed instruction in a separate module" (fun () ->
      let dump number =
        let module_, entry = constant number in
        Cranelift.dump module_ ~entry
      in
      let first = dump 42 in
      equal_string ~expected:first (dump 42);
      require (first <> dump 43) "a changed constant produced identical IR";
      require
        (Exec.contains (dump min_int) (Printf.sprintf "iconst.i64 %d" min_int))
        "the signed immediate changed in the dump");
  it "should dump a verified loop without executing it" (fun () ->
      let module_ = Cranelift.create () in
      let entry = Cranelift.declare module_ ~parameters:0 in
      let first, _ = Cranelift.block entry ~parameters:0 in
      let loop, _ = Cranelift.block entry ~parameters:0 in
      Cranelift.jump first loop [||];
      Cranelift.jump loop loop [||];
      require
        (Exec.contains
           (Cranelift.dump module_ ~entry)
           "block1:\n    jump block1\n")
        "the loop backedge is missing");
  it "should refuse a dump larger than its snapshot limit" (fun () ->
      let module_ = Cranelift.create () in
      let entry = Cranelift.declare module_ ~parameters:0 in
      let body, _ = Cranelift.block entry ~parameters:0 in
      for _ = 1 to 50_000 do
        ignore (Cranelift.iconst body 0)
      done;
      Cranelift.return body (Cranelift.iconst body 0);
      raises ~expected:"Cranelift dump exceeds the byte limit"
        ~matches:(function
          | Cranelift.Error "Cranelift dump exceeds the byte limit" -> true
          | _ -> false)
        (fun () -> ignore (Cranelift.dump module_ ~entry)));
  it "should ensure that owners, arity, and termination are checked" (fun () ->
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
      errors (fun () -> ignore (Cranelift.iconst body 1)));
  it "should ensure that resource limits precede buffer growth" (fun () ->
      invalid_argument (fun () -> ignore (Cranelift.create ~max_words:3 ()));
      let module_ = Cranelift.create ~max_words:10 () in
      let entry = Cranelift.declare module_ ~parameters:0 in
      let body, _ = Cranelift.block entry ~parameters:0 in
      errors (fun () -> ignore (Cranelift.iconst body 42));
      errors (fun () -> ignore (Cranelift.run module_ ~entry)));
  it "should ensure that the verifier rejects non-dominating values" (fun () ->
      let module_, entry = constant 42 in
      let invalid = Cranelift.declare module_ ~parameters:0 in
      let first, _ = Cranelift.block invalid ~parameters:0 in
      let yes, _ = Cranelift.block invalid ~parameters:0 in
      let no, _ = Cranelift.block invalid ~parameters:0 in
      Cranelift.branch first (Cranelift.iconst first 1) ~yes ~no;
      let only_yes = Cranelift.iconst yes 42 in
      Cranelift.return yes only_yes;
      Cranelift.return no only_yes;
      errors (fun () -> ignore (Cranelift.run module_ ~entry));
      errors (fun () -> ignore (Cranelift.dump module_ ~entry)));
  it "should ensure that independent domains own their JIT memory" (fun () ->
      let jobs =
        Parallel.map ~max_workers:4
          (fun offset ->
            let module_, entry = constant (offset + 40) in
            Cranelift.run module_ ~entry)
          [ 0; 1; 2; 3 ]
      in
      List.iteri
        (fun offset value -> equal_word ~expected:(offset + 40) value)
        jobs)
