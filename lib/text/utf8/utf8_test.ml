open Test_support

let () =
  describe "utf8"
    [
      it
        "should ensure that every Unicode scalar agrees with the standard \
         encoder" (fun () ->
          let buffer = Bytes.create 4 in
          let encoded = Bytes.create 4 in
          for scalar = 0 to 0x10ffff do
            if Uchar.is_valid scalar then (
              let width =
                Bytes.set_utf_8_uchar buffer 0 (Uchar.of_int scalar)
              in
              equal_int ~expected:width
                (Utf8.encode_into encoded ~offset:0 scalar);
              for index = 0 to width - 1 do
                require
                  (Bytes.get encoded index = Bytes.get buffer index)
                  "owned encoder differs from the standard encoder"
              done;
              let text = Bytes.sub_string buffer 0 width in
              let decoded = Utf8.decode text ~offset:0 in
              equal_int ~expected:scalar decoded.#scalar;
              equal_int ~expected:width decoded.#width)
            else
              invalid_argument (fun () ->
                  ignore (Utf8.encode_into encoded ~offset:0 scalar))
          done);
      (* Bytes around the written scalar keep their values. *)
      it "should ensure that encoding writes only its own bytes" (fun () ->
          List.iter
            (fun scalar ->
              let output = Bytes.make 8 '\x55' in
              let width = Utf8.encode_into output ~offset:2 scalar in
              for index = 0 to 7 do
                if index < 2 || index >= 2 + width then
                  require
                    (Bytes.get output index = '\x55')
                    (Printf.sprintf "encoding U+%04X changed byte %d" scalar
                       index)
              done)
            [ 0x41; 0xe9; 0x20ac; 0x1f600 ]);
      it
        "should ensure that malformed sequences are rejected one byte at a time"
        (fun () ->
          List.iter
            (fun text ->
              require (not (Utf8.valid text)) "malformed UTF-8 was accepted";
              let decoded = Utf8.decode text ~offset:0 in
              equal_int ~expected:(-1) decoded.#scalar;
              equal_int ~expected:1 decoded.#width)
            [
              "\x80";
              "\xc0\x80";
              "\xc1\xbf";
              "\xc2";
              "\xe0\x80\x80";
              "\xed\xa0\x80";
              "\xf0\x80\x80\x80";
              "\xf4\x90\x80\x80";
              "\xf5\x80\x80\x80";
              "\xff";
              "\xe2\x82";
              "\xf0\x90\x80";
              (* A lead byte followed by a byte that does not continue it. *)
              "\xc2A";
              "\xe2\x82A";
              "\xf0\x90\x80A";
            ]);
      it
        "should ensure that 20,000 byte sequences agree with the standard \
         decoder" (fun () ->
          let random = Random.State.make [| 0x3629 |] in
          for _ = 1 to 20000 do
            let text =
              String.init
                (1 + Random.State.int random 8)
                (fun _ -> Char.chr (Random.State.int random 256))
            in
            for offset = 0 to String.length text - 1 do
              let expected = String.get_utf_8_uchar text offset in
              let actual = Utf8.decode text ~offset in
              if Uchar.utf_decode_is_valid expected then (
                equal_int
                  ~expected:(Uchar.to_int (Uchar.utf_decode_uchar expected))
                  actual.#scalar;
                equal_int
                  ~expected:(Uchar.utf_decode_length expected)
                  actual.#width)
              else equal_int ~expected:(-1) actual.#scalar
            done
          done);
      it "should ensure that whitespace and boundaries are explicit" (fun () ->
          require (Utf8.valid "") "empty input is invalid";
          require (Utf8.valid "Agda λ → ∀\000") "valid input was rejected";
          List.iter
            (fun scalar -> require (Utf8.is_space scalar) "a space was missed")
            [ 9; 10; 13; 32; 0xa0; 0x2003; 0x2028; 0x3000 ];
          List.iter
            (fun scalar ->
              require (not (Utf8.is_space scalar)) "a non-space matched")
            [ -1; 0; 0x41; 0x200b; 0x10ffff ];
          List.iter
            (fun offset ->
              invalid_argument (fun () ->
                  let _ = Utf8.decode "a" ~offset in
                  ()))
            [ -1; 1; min_int; max_int ]);
      it "should ensure that rejected encoding preserves the destination"
        (fun () ->
          let output = Bytes.of_string "sentinel" in
          List.iter
            (fun scalar ->
              invalid_argument (fun () ->
                  ignore (Utf8.encode_into output ~offset:0 scalar));
              equal_string ~expected:"sentinel" (Bytes.to_string output))
            [ -1; 0xd800; 0xdfff; 0x110000; max_int ];
          List.iter
            (fun offset ->
              invalid_argument (fun () ->
                  ignore (Utf8.encode_into output ~offset 0x10ffff));
              equal_string ~expected:"sentinel" (Bytes.to_string output))
            [ -1; 7; max_int ]);
    ]
