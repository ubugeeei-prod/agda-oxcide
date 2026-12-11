let describe, assert_eq, require, fail =
  Test.(describe, assert_eq, require, fail)

let () =
  describe "lower" @@ fun it ->
  let checked =
    lazy
      (match
         Check.run ~path:"programs.agda"
           (Source.of_string
              {|module programs where
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

boolean : Bool
boolean = false

natural : Nat
natural = 6 * 7

kind : Set₁
kind = Set
|})
       with
      | Ok checked -> checked
      | Error error -> fail error.message)
  in
  let lower name =
    let checked = Lazy.force checked in
    let qualified = "programs." ^ name in
    let rec find id =
      if id = Check.Hir.global_count checked then fail ("missing " ^ qualified)
      else if String.equal (Check.Hir.global_name checked id) qualified then id
      else find (id + 1)
    in
    Lower.lower checked ~entry:(find Check.Hir.first_definition)
  in
  it "should execute and dump the same admitted scalar programs" (fun () ->
      List.iter
        (fun (name, expected) ->
          let program = Result.get_ok (lower name) in
          assert_eq ~expected:(Ok expected) (Lower.run program);
          let dump = Result.get_ok (Lower.dump program) in
          require
            (String.starts_with ~prefix:"function u0:0() -> i64 " dump)
            "missing the zero-argument CLIF function";
          assert_eq ~expected:(Ok expected) (Lower.run program))
        [ ("boolean", Lower.Bool false); ("natural", Lower.Nat 42) ]);
  it "should publish an object only within its byte budget" (fun () ->
      List.iter
        (fun name ->
          let program = Result.get_ok (lower name) in
          let bytes =
            Result.get_ok (Lower.object_code ~max_bytes:65536 program)
          in
          let length = String.length bytes in
          require (length > 0) "expected a native object";
          assert_eq ~expected:(Ok bytes)
            (Lower.object_code ~max_bytes:length program);
          match Lower.object_code ~max_bytes:(length - 1) program with
          | Error (Lower.Limit _) -> ()
          | _ -> fail "expected a native object byte limit")
        [ "boolean"; "natural" ]);
  it "should refuse a checked result type outside the native subset" (fun () ->
      match lower "kind" with
      | Error (Lower.Unsupported _) -> ()
      | _ -> fail "expected an unsupported result type")
