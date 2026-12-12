open Test
open Nat128

let parse s = Option.get (of_digits ~radix:10 s)
let decimal x = to_string (Option.get x)

let () =
  describe "bounded unsigned arithmetic" @@ fun it ->
  it "should distinguish overflow from malformed or separated digits" (fun () ->
      List.iter
        (fun s -> assert_eq ~expected:None (of_digits ~radix:10 s))
        [
          "";
          "_";
          "1_";
          "_1";
          "1__2";
          "a";
          "!";
          "340282366920938463463374607431768211456";
        ];
      List.iter
        (fun radix -> assert_eq ~expected:None (of_digits ~radix "2"))
        [ 1; 2; 17 ];
      assert_eq ~expected:(Some (of_int 255)) (of_digits ~radix:16 "f_F");
      assert_eq ~expected:(Some (of_int 10)) (of_digits ~radix:2 "10_10");
      assert_eq
        ~expected:(Some (of_int 0))
        (of_digits ~radix:10 (String.make 10000 '0')));
  it "should preserve the int boundary and both unsigned word halves" (fun () ->
      assert_eq ~expected:(Some max_int) (to_int (of_int max_int));
      assert_eq ~expected:None
        (to_int (Option.get (add (of_int max_int) (of_int 1))));
      List.iter
        (fun (high, low) ->
          assert_eq ~expected:(high, low) (low_word (of_word ~high ~low)))
        [ (0, 0); (0xffff_ffff, 0x8000_0000); (0x8000_0000, 0xffff_ffff) ];
      assert_eq ~expected:(0, 3) (low_word (parse "18446744073709551619"));
      List.iter
        (fun f ->
          raises ~expected:"invalid argument"
            ~matches:(function Invalid_argument _ -> true | _ -> false)
            f)
        [
          (fun () -> ignore (of_int (-1)));
          (fun () -> ignore (of_word ~high:(-1) ~low:0));
          (fun () -> ignore (of_word ~high:0 ~low:(-1)));
          (fun () -> ignore (of_word ~high:0x1_0000_0000 ~low:0));
          (fun () -> ignore (of_word ~high:0 ~low:0x1_0000_0000));
        ]);
  it "should retain the leading one at decimal powers of ten" (fun () ->
      for exponent = 0 to 38 do
        let digits = "1" ^ String.make exponent '0' in
        assert_eq ~expected:digits (to_string (parse digits))
      done);
  it "should propagate carries and borrows across all sixteen bytes" (fun () ->
      let largest = "340282366920938463463374607431768211455" in
      let top = parse largest and one = of_int 1 in
      let base = parse "18446744073709551616" in
      assert_eq ~expected:largest (decimal (add (sub top one) one));
      assert_eq ~expected:None (add top one);
      assert_eq ~expected:None (mul top (of_int 2));
      assert_eq ~expected:None (mul base base);
      let top_byte = parse "1329227995784915872903807060280344576" in
      assert_eq ~expected:None (mul (of_int 256) top_byte);
      assert_eq ~expected:None (mul top_byte (of_int 256));
      assert_eq ~expected:largest
        (decimal (mul (sub base one) (Option.get (add base one))));
      assert_eq ~expected:"0" (to_string (sub one base));
      assert_eq ~expected:None (div_mod top (of_int 0));
      assert_eq ~expected:(Some (sub base one, sub base one)) (div_mod top base);
      assert_eq ~expected:(Some (one, of_int 0)) (div_mod top top));
  it "should agree with machine arithmetic over small inputs" (fun () ->
      for i = 0 to 128 do
        let a = i * 1234567 and b = (i * 13) + 1 in
        let x = of_int a and y = of_int b in
        assert_eq ~expected:(Some (of_int (a + b))) (add x y);
        assert_eq ~expected:(Some (of_int (a * b))) (mul x y);
        assert_eq ~expected:(of_int (max 0 (a - b))) (sub x y);
        assert_eq
          ~expected:(Some (of_int (a / b), of_int (a mod b)))
          (div_mod x y)
      done)
