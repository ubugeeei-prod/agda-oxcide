let describe, assert_eq, require = Test.(describe, assert_eq, require)

let read contents =
  Exec.with_directory (fun directory ->
      let path = Filename.concat directory "Case.flags" in
      Out_channel.with_open_bin path (fun channel ->
          output_string channel contents);
      Upstream_flags.read path)

let () =
  describe "upstream flags" @@ fun it ->
  it "should check upstream terms twice by default" (fun () ->
      assert_eq ~expected:[ "--double-check" ]
        (Upstream_flags.agda Upstream_flags.default);
      assert_eq ~expected:[] (Upstream_flags.agx Upstream_flags.default));
  it "should share safety and apply the last double-check setting" (fun () ->
      match read "--double-check\t--safe\r\n--no-double-check " with
      | Error message -> Test.fail message
      | Ok flags ->
          assert_eq
            ~expected:[ "--no-double-check"; "--safe" ]
            (Upstream_flags.agda flags);
          assert_eq ~expected:[ "--safe" ] (Upstream_flags.agx flags));
  it "should reject flags outside the supported checking options" (fun () ->
      match read "--safe --compile" with
      | Ok _ -> Test.fail "accepted a backend flag"
      | Error message ->
          require
            (Test.contains message "unsupported upstream flag \"--compile\"")
            message)
