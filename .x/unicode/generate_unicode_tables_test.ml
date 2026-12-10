let describe, assert_eq, equal_string, require =
  Test.(describe, assert_eq, equal_string, require)

let () =
  let executable = Unix.realpath Sys.argv.(1) in
  describe "generate_unicode_tables" @@ fun it ->
  it "should encode checked case pairs and repeat the same output" (fun () ->
      Exec.with_directory (fun directory ->
          let input = Filename.concat directory "unicode.txt" in
          let oracle = Filename.concat directory "oracle.bin" in
          let row code category upper lower =
            let fields = Array.make 15 "" in
            fields.(0) <- code;
            fields.(2) <- category;
            fields.(12) <- upper;
            fields.(13) <- lower;
            String.concat ";" (Array.to_list fields)
          in
          Out_channel.with_open_text input (fun out ->
              Printf.fprintf out "%s\n%s\n"
                (row "0041" "Lu" "" "0061")
                (row "0061" "Ll" "0041" ""));
          let bytes = Bytes.create (0x110000 * 9) in
          for scalar = 0 to 0x10ffff do
            let offset = scalar * 9 in
            let flags, upper, lower =
              match scalar with
              | 9 | 10 | 11 | 12 | 13 -> (8, scalar, scalar)
              | 0x41 -> (6, 0x41, 0x61)
              | 0x61 -> (7, 0x41, 0x61)
              | _ -> (0, scalar, scalar)
            in
            Bytes.set_uint8 bytes offset flags;
            Bytes.set_int32_le bytes (offset + 1) (Int32.of_int upper);
            Bytes.set_int32_le bytes (offset + 5) (Int32.of_int lower)
          done;
          Out_channel.with_open_bin oracle (fun out -> output_bytes out bytes);
          let checked = Exec.run [ executable; input; oracle ] in
          assert_eq ~expected:(Exec.Exited 0) checked.status;
          require
            (Exec.contains checked.stdout "let uppercase_deltas =")
            "the generated source must include the case dictionary";
          let repeated = Exec.run [ executable; input ] in
          assert_eq ~expected:(Exec.Exited 0) repeated.status;
          equal_string ~expected:checked.stdout repeated.stdout;
          Out_channel.with_open_bin oracle (fun _ -> ());
          let truncated = Exec.run [ executable; input; oracle ] in
          assert_eq ~expected:(Exec.Exited 2) truncated.status;
          require
            (Exec.contains truncated.stderr "incorrect Unicode oracle length")
            "a truncated oracle must fail explicitly"))
