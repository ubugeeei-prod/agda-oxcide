type visibility = Explicit | Implicit

type term =
  | Var of int
  | Global of int
  | Sort of int
  | Pi of visibility * term * term
  | Lam of visibility * term
  | App of visibility * term * term
  | Elim of {
      datatype : int;
      universe : int;
      motive : term;
      branches : term list;
      scrutinee : term;
    }

type error =
  | Unbound_variable of int
  | Unknown_global of int
  | Expected_type
  | Cannot_infer_lambda
  | Not_a_function
  | Visibility_mismatch
  | Type_mismatch
  | Invalid_universe
  | Expected_datatype
  | Expected_constructor
  | Constructor_result
  | Constructor_universe
  | Recursive_field
  | Opaque_global
  | Branch_count

exception Error of error
exception Constructor_error of int * error

type resource = Steps | Depth | Globals | Constructors | Fields

exception Resource_exhausted of resource

type value =
  | Universe of int
  | Function of visibility * value * closure
  | Abstraction of visibility * closure
  | Neutral of neutral
  | Delayed of {
      datatype : int;
      universe : int;
      motive : value;
      branches : value array;
      scrutinee : value;
      mutable result : value option;
    }

and closure =
  | Syntax of { environment : value list; body : term }
  | Branch_argument of {
      metadata : constructor;
      field : int;
      motive : value;
      constructor : value;
      visibility : visibility;
      codomain : closure;
    }
  | Branch_hypothesis of {
      metadata : constructor;
      field : int;
      motive : value;
      constructor : value;
      type_ : value;
    }

and neutral =
  | Local of int
  | Constant of int
  | Apply of visibility * neutral * value
  | Eliminated of {
      datatype : int;
      universe : int;
      motive : value;
      branches : value array;
      scrutinee : neutral;
    }

and datatype = {
  global : int;
  level : int;
  type_ : value;
  value : value;
  mutable constructors : constructor array;
  mutable complete : bool;
}

and constructor = {
  global : int;
  datatype : int;
  ordinal : int;
  type_ : value;
  value : value;
  fields : string;
}

type binding =
  | Defined of { type_ : value; value : value; body : term }
  | Datatype of datatype
  | Constructor of constructor

type t = {
  mutable remaining : int;
  max_depth : int;
  max_globals : int;
  mutable bindings : binding option array;
  mutable count : int;
  mutable declaring : bool;
}

let create ?(max_steps = 1_000_000) ?(max_depth = 256) ?(max_globals = 100_000)
    () =
  if max_steps < 0 || max_depth < 0 || max_globals < 0 then
    invalid_arg "Typing.create: negative resource limit";
  {
    remaining = max_steps;
    max_depth;
    max_globals;
    bindings = [||];
    count = 0;
    declaring = false;
  }

let globals typing = typing.count
let remaining_steps typing = typing.remaining

let tick typing depth =
  if depth > typing.max_depth then raise (Resource_exhausted Depth);
  if typing.remaining = 0 then raise (Resource_exhausted Steps);
  typing.remaining <- typing.remaining - 1

let rec lookup_at values remaining requested =
  match values with
  | value :: _ when remaining = 0 -> value
  | _ :: rest -> lookup_at rest (remaining - 1) requested
  | [] -> raise (Error (Unbound_variable requested))

let lookup values index =
  if index < 0 then raise (Error (Unbound_variable index));
  lookup_at values index index

let binding typing index =
  if index < 0 || index >= typing.count then
    raise (Error (Unknown_global index));
  match typing.bindings.(index) with
  | Some binding -> binding
  | None -> assert false

let binding_type = function
  | Defined { type_; _ } -> type_
  | Datatype data -> data.type_
  | Constructor constructor -> constructor.type_

let binding_value = function
  | Defined { value; _ } -> value
  | Datatype data -> data.value
  | Constructor constructor -> constructor.value

let ensure_published typing =
  if typing.declaring then
    invalid_arg "Typing: a datatype declaration is not published"

let append_binding typing binding =
  if typing.count = typing.max_globals then raise (Resource_exhausted Globals);
  if typing.count = Array.length typing.bindings then (
    let capacity = Array.length typing.bindings in
    let added = min (max 8 capacity) (typing.max_globals - capacity) in
    if added > Sys.max_array_length - capacity then
      raise (Resource_exhausted Globals);
    let bindings = Array.make (capacity + added) None in
    Array.blit typing.bindings 0 bindings 0 capacity;
    typing.bindings <- bindings);
  let global = typing.count in
  typing.bindings.(global) <- Some binding;
  typing.count <- global + 1;
  global

let checked_data typing global =
  match binding typing global with
  | Datatype data when data.complete -> data
  | _ -> raise (Error Expected_datatype)

let checked_constructor typing global =
  match binding typing global with
  | Constructor constructor -> constructor
  | _ -> raise (Error Expected_constructor)

type constructor_view = #{ datatype : int; ordinal : int; fields : int }
type field_view = #{ visibility : visibility; recursive : bool }

let datatype_level typing global =
  ensure_published typing;
  (checked_data typing global).level

let constructors typing global =
  ensure_published typing;
  Array.to_list (checked_data typing global).constructors
  |> List.map (fun (constructor : constructor) -> constructor.global)

let[@zero_alloc] constructor typing global =
  ensure_published typing;
  let constructor = checked_constructor typing global in
  #{
     datatype = constructor.datatype;
     ordinal = constructor.ordinal;
     fields = String.length constructor.fields;
   }

let[@zero_alloc] field typing ~constructor:global index =
  ensure_published typing;
  let constructor = checked_constructor typing global in
  if index < 0 || index >= String.length constructor.fields then
    invalid_arg "Typing.field: invalid field index";
  let flags = Char.code constructor.fields.[index] in
  #{
     visibility = (if flags land 1 = 0 then Explicit else Implicit);
     recursive = flags land 2 <> 0;
   }

let same_visibility expected actual =
  if expected <> actual then raise (Error Visibility_mismatch)

let rec evaluate typing depth environment term =
  tick typing depth;
  match term with
  | Var index -> lookup environment index
  | Global index -> binding_value (binding typing index)
  | Sort level -> Universe level
  | Pi (visibility, domain, body) ->
      Function
        ( visibility,
          evaluate typing (depth + 1) environment domain,
          Syntax { environment; body } )
  | Lam (visibility, body) ->
      Abstraction (visibility, Syntax { environment; body })
  | App (visibility, fn, argument) ->
      let fn = evaluate typing (depth + 1) environment fn in
      let argument = evaluate typing (depth + 1) environment argument in
      apply typing (depth + 1) visibility fn argument
  | Elim { datatype; universe; motive; branches; scrutinee } ->
      let data = checked_data typing datatype in
      let motive = evaluate typing (depth + 1) environment motive in
      let remaining = ref branches in
      let branches =
        Array.init (Array.length data.constructors) (fun _ ->
            tick typing depth;
            match !remaining with
            | [] -> raise (Error Branch_count)
            | term :: rest ->
                remaining := rest;
                evaluate typing (depth + 1) environment term)
      in
      if !remaining <> [] then raise (Error Branch_count);
      eliminate typing (depth + 1) datatype universe motive branches
        (evaluate typing (depth + 1) environment scrutinee)

and instantiate typing depth closure argument =
  match closure with
  | Syntax { environment; body } ->
      evaluate typing depth (argument :: environment) body
  | Branch_argument
      { metadata; field; motive; constructor; visibility; codomain } ->
      let type_ = instantiate typing (depth + 1) codomain argument in
      let constructor =
        apply typing (depth + 1) visibility constructor argument
      in
      if Char.code metadata.fields.[field] land 2 = 0 then
        branch_type typing (depth + 1) metadata (field + 1) motive type_
          constructor
      else
        Function
          ( Explicit,
            apply typing (depth + 1) Explicit motive argument,
            Branch_hypothesis
              { metadata; field = field + 1; motive; constructor; type_ } )
  | Branch_hypothesis { metadata; field; motive; constructor; type_ } ->
      branch_type typing depth metadata field motive type_ constructor

and apply typing depth visibility fn argument =
  tick typing depth;
  match force typing depth fn with
  | Abstraction (expected, closure) ->
      same_visibility expected visibility;
      instantiate typing (depth + 1) closure argument
  | Neutral neutral -> Neutral (Apply (visibility, neutral, argument))
  | _ -> raise (Error Not_a_function)

and branch_type typing depth metadata field motive type_ constructor =
  tick typing depth;
  match force typing depth type_ with
  | Function (visibility, domain, codomain) ->
      Function
        ( visibility,
          domain,
          Branch_argument
            { metadata; field; motive; constructor; visibility; codomain } )
  | _ -> apply typing (depth + 1) Explicit motive constructor

and constructor_spine typing depth arguments = function
  | Constant global -> Some (global, arguments)
  | Apply (visibility, fn, argument) ->
      tick typing depth;
      constructor_spine typing (depth + 1)
        ((visibility, argument) :: arguments)
        fn
  | Local _ | Eliminated _ -> None

and eliminate typing depth datatype universe motive branches scrutinee =
  match force typing depth scrutinee with
  | Neutral neutral -> (
      tick typing depth;
      let suspended () =
        Neutral
          (Eliminated
             { datatype; universe; motive; branches; scrutinee = neutral })
      in
      match constructor_spine typing depth [] neutral with
      | Some (global, arguments) -> (
          match binding typing global with
          | Constructor metadata when metadata.datatype = datatype ->
              let rec reduce field result = function
                | [] ->
                    if field <> String.length metadata.fields then
                      raise (Error Branch_count);
                    result
                | (visibility, argument) :: rest ->
                    tick typing depth;
                    if field = String.length metadata.fields then
                      raise (Error Branch_count);
                    let result =
                      apply typing (depth + 1) visibility result argument
                    in
                    let result =
                      if Char.code metadata.fields.[field] land 2 = 0 then
                        result
                      else
                        apply typing (depth + 1) Explicit result
                          (Delayed
                             {
                               datatype;
                               universe;
                               motive;
                               branches;
                               scrutinee = argument;
                               result = None;
                             })
                    in
                    reduce (field + 1) result rest
              in
              reduce 0 branches.(metadata.ordinal) arguments
          | Constructor _ | Datatype _ -> raise (Error Type_mismatch)
          | Defined _ -> suspended ())
      | None -> suspended ())
  | _ -> raise (Error Expected_datatype)

and[@inline always] force typing depth = function
  | Delayed delayed -> (
      tick typing depth;
      match delayed.result with
      | Some result -> result
      | None ->
          let result =
            force typing (depth + 1)
              (eliminate typing (depth + 1) delayed.datatype delayed.universe
                 delayed.motive delayed.branches delayed.scrutinee)
          in
          delayed.result <- Some result;
          result)
  | value -> value

let universe typing depth value =
  match force typing depth value with
  | Universe level -> level
  | _ -> raise (Error Expected_type)

let rec convertible typing depth level left right =
  tick typing depth;
  left == right
  ||
  match (force typing depth left, force typing depth right) with
  | Universe left, Universe right -> left = right
  | Function (lv, ld, lc), Function (rv, rd, rc) ->
      lv = rv
      && convertible typing (depth + 1) level ld rd
      &&
      let fresh = Neutral (Local level) in
      convertible typing (depth + 1) (level + 1)
        (instantiate typing (depth + 1) lc fresh)
        (instantiate typing (depth + 1) rc fresh)
  | Abstraction (lv, lc), Abstraction (rv, rc) ->
      lv = rv
      &&
      let fresh = Neutral (Local level) in
      convertible typing (depth + 1) (level + 1)
        (instantiate typing (depth + 1) lc fresh)
        (instantiate typing (depth + 1) rc fresh)
  | Abstraction (visibility, closure), other ->
      let fresh = Neutral (Local level) in
      convertible typing (depth + 1) (level + 1)
        (instantiate typing (depth + 1) closure fresh)
        (apply typing (depth + 1) visibility other fresh)
  | other, Abstraction (visibility, closure) ->
      let fresh = Neutral (Local level) in
      convertible typing (depth + 1) (level + 1)
        (apply typing (depth + 1) visibility other fresh)
        (instantiate typing (depth + 1) closure fresh)
  | Neutral left, Neutral right ->
      neutral_equal typing (depth + 1) level left right
  | _ -> false

and neutral_equal typing depth level left right =
  tick typing depth;
  match (left, right) with
  | Local left, Local right -> left = right
  | Constant left, Constant right -> left = right
  | Eliminated left, Eliminated right ->
      left.datatype = right.datatype
      && left.universe = right.universe
      && neutral_equal typing (depth + 1) level left.scrutinee right.scrutinee
      && convertible typing (depth + 1) level left.motive right.motive
      && Array.length left.branches = Array.length right.branches
      &&
      let equal = ref true in
      let index = ref 0 in
      while !equal && !index < Array.length left.branches do
        equal :=
          convertible typing (depth + 1) level left.branches.(!index)
            right.branches.(!index);
        incr index
      done;
      !equal
  | Apply (lv, lf, la), Apply (rv, rf, ra) ->
      lv = rv
      && neutral_equal typing (depth + 1) level lf rf
      && convertible typing (depth + 1) level la ra
  | _ -> false

let rec infer_value typing depth types environment level term =
  tick typing depth;
  match term with
  | Var index -> lookup types index
  | Global index -> binding_type (binding typing index)
  | Sort universe ->
      if universe < 0 || universe >= 1024 then raise (Error Invalid_universe);
      Universe (universe + 1)
  | Pi (_, domain, codomain) ->
      let domain_level =
        universe typing depth
          (infer_value typing (depth + 1) types environment level domain)
      in
      let domain_type = evaluate typing (depth + 1) environment domain in
      let fresh = Neutral (Local level) in
      let codomain_level =
        universe typing depth
          (infer_value typing (depth + 1) (domain_type :: types)
             (fresh :: environment) (level + 1) codomain)
      in
      Universe (max domain_level codomain_level)
  | Lam _ -> raise (Error Cannot_infer_lambda)
  | App (visibility, fn, argument) -> (
      match
        force typing depth
          (infer_value typing (depth + 1) types environment level fn)
      with
      | Function (expected, domain, codomain) ->
          same_visibility expected visibility;
          check_value typing (depth + 1) types environment level argument domain;
          instantiate typing (depth + 1) codomain
            (evaluate typing (depth + 1) environment argument)
      | _ -> raise (Error Not_a_function))
  | Elim { datatype; universe = target; motive; branches; scrutinee } ->
      if target < 0 || target >= 1024 then raise (Error Invalid_universe);
      let data = checked_data typing datatype in
      check_value typing (depth + 1) types environment level scrutinee
        data.value;
      let motive_type =
        Function
          (Explicit, data.value, Syntax { environment = []; body = Sort target })
      in
      check_value typing (depth + 1) types environment level motive motive_type;
      let motive = evaluate typing (depth + 1) environment motive in
      let rec check_branches ordinal = function
        | [] ->
            if ordinal <> Array.length data.constructors then
              raise (Error Branch_count)
        | term :: rest ->
            tick typing depth;
            if ordinal = Array.length data.constructors then
              raise (Error Branch_count);
            let metadata = data.constructors.(ordinal) in
            let expected =
              branch_type typing (depth + 1) metadata 0 motive metadata.type_
                metadata.value
            in
            check_value typing (depth + 1) types environment level term expected;
            check_branches (ordinal + 1) rest
      in
      check_branches 0 branches;
      apply typing (depth + 1) Explicit motive
        (evaluate typing (depth + 1) environment scrutinee)

and check_value typing depth types environment level term expected =
  tick typing depth;
  match (term, force typing depth expected) with
  | Lam (visibility, body), Function (required, domain, codomain) ->
      same_visibility required visibility;
      let fresh = Neutral (Local level) in
      check_value typing (depth + 1) (domain :: types) (fresh :: environment)
        (level + 1) body
        (instantiate typing (depth + 1) codomain fresh)
  | _ ->
      let inferred =
        infer_value typing (depth + 1) types environment level term
      in
      if not (convertible typing (depth + 1) level inferred expected) then
        raise (Error Type_mismatch)

let rec quote typing depth level value =
  tick typing depth;
  match force typing depth value with
  | Universe universe -> Sort universe
  | Function (visibility, domain, codomain) ->
      let fresh = Neutral (Local level) in
      Pi
        ( visibility,
          quote typing (depth + 1) level domain,
          quote typing (depth + 1) (level + 1)
            (instantiate typing (depth + 1) codomain fresh) )
  | Abstraction (visibility, closure) ->
      Lam
        ( visibility,
          quote typing (depth + 1) (level + 1)
            (instantiate typing (depth + 1) closure (Neutral (Local level))) )
  | Neutral neutral -> quote_neutral typing (depth + 1) level neutral
  | Delayed _ -> assert false

and quote_neutral typing depth level = function
  | Eliminated { datatype; universe; motive; branches; scrutinee } ->
      tick typing depth;
      Elim
        {
          datatype;
          universe;
          motive = quote typing (depth + 1) level motive;
          branches =
            Array.to_list (Array.map (quote typing (depth + 1) level) branches);
          scrutinee = quote_neutral typing (depth + 1) level scrutinee;
        }
  | Constant global -> Global global
  | Local local ->
      if local < 0 || local >= level then raise (Error (Unbound_variable local));
      Var (level - local - 1)
  | Apply (visibility, fn, argument) ->
      tick typing depth;
      App
        ( visibility,
          quote_neutral typing (depth + 1) level fn,
          quote typing (depth + 1) level argument )

let validated_type typing type_ =
  ignore (universe typing 0 (infer_value typing 0 [] [] 0 type_));
  evaluate typing 0 [] type_

let sort_level typing type_ =
  ensure_published typing;
  universe typing 0 (validated_type typing type_)

type expected = {
  typing : t;
  type_ : value;
  level : int;
  types : value list;
  environment : value list;
}

let prepare typing type_ =
  ensure_published typing;
  {
    typing;
    type_ = validated_type typing type_;
    level = 0;
    types = [];
    environment = [];
  }

let locals expected = expected.level

let accepts expected term =
  ensure_published expected.typing;
  try
    check_value expected.typing 0 expected.types expected.environment
      expected.level term expected.type_;
    true
  with Error _ -> false

let visibility expected =
  ensure_published expected.typing;
  match force expected.typing 0 expected.type_ with
  | Function (visibility, _, _) -> Some visibility
  | _ -> None

let enter expected =
  ensure_published expected.typing;
  tick expected.typing expected.level;
  match force expected.typing 0 expected.type_ with
  | Function (_, domain, codomain) ->
      let fresh = Neutral (Local expected.level) in
      {
        expected with
        level = expected.level + 1;
        types = domain :: expected.types;
        environment = fresh :: expected.environment;
        type_ = instantiate expected.typing (expected.level + 1) codomain fresh;
      }
  | _ -> raise (Error Not_a_function)

type split = {
  visibility : visibility;
  datatype : int;
  universe : int;
  motive : term;
  branches : expected list;
}

let split expected =
  ensure_published expected.typing;
  let typing = expected.typing in
  tick typing expected.level;
  match force typing 0 expected.type_ with
  | Function (visibility, domain, codomain) ->
      let data =
        match force typing 0 domain with
        | Neutral (Constant global) -> checked_data typing global
        | _ -> raise (Error Expected_datatype)
      in
      let entered = enter expected in
      let result_type = quote typing 0 entered.level entered.type_ in
      let target =
        universe typing 0
          (infer_value typing 0 entered.types entered.environment entered.level
             result_type)
      in
      if target < 0 || target >= 1024 then raise (Error Invalid_universe);
      let motive = Abstraction (Explicit, codomain) in
      let branches =
        Array.to_list
          (Array.map
             (fun metadata ->
               {
                 entered with
                 type_ =
                   branch_type typing 0 metadata 0 motive metadata.type_
                     metadata.value;
               })
             data.constructors)
      in
      {
        visibility;
        datatype = data.global;
        universe = target;
        motive = quote typing 0 entered.level motive;
        branches;
      }
  | _ -> raise (Error Not_a_function)

let check typing ~type_ term =
  ensure_published typing;
  check_value typing 0 [] [] 0 term (validated_type typing type_)

let infer typing term =
  ensure_published typing;
  quote typing 0 0 (infer_value typing 0 [] [] 0 term)

let normalize typing ~type_ term =
  check typing ~type_ term;
  quote typing 0 0 (evaluate typing 0 [] term)

let define_prepared expected ~body =
  ensure_published expected.typing;
  if expected.level <> 0 then
    invalid_arg "Typing.define_prepared: expected a closed root type";
  let typing = expected.typing in
  if typing.count = typing.max_globals then raise (Resource_exhausted Globals);
  let type_ = expected.type_ in
  check_value typing 0 [] [] 0 body type_;
  let value = evaluate typing 0 [] body in
  append_binding typing (Defined { type_; value; body })

let define typing ~type_ ~body = define_prepared (prepare typing type_) ~body

let global_type typing index =
  ensure_published typing;
  quote typing 0 0 (binding_type (binding typing index))

let definition typing index =
  ensure_published typing;
  match binding typing index with
  | Defined { body; _ } -> body
  | Datatype _ | Constructor _ -> raise (Error Opaque_global)

let rec mentions typing depth global = function
  | Elim { datatype; motive; branches; scrutinee; _ } ->
      tick typing depth;
      datatype = global
      || mentions typing (depth + 1) global motive
      || mentions typing (depth + 1) global scrutinee
      || List.exists (mentions typing (depth + 1) global) branches
  | Global actual ->
      tick typing depth;
      actual = global
  | Sort _ | Var _ ->
      tick typing depth;
      false
  | Pi (_, domain, codomain) | App (_, domain, codomain) ->
      tick typing depth;
      mentions typing (depth + 1) global domain
      || mentions typing (depth + 1) global codomain
  | Lam (_, body) ->
      tick typing depth;
      mentions typing (depth + 1) global body

let constructor_fields typing (data : datatype) type_ =
  let flags = Bytes.create 256 in
  let rec fields count type_ =
    match force typing count type_ with
    | Function (visibility, domain, codomain) ->
        tick typing count;
        if count = 256 then raise (Resource_exhausted Fields);
        let domain = force typing count domain in
        let recursive =
          match domain with
          | Neutral (Constant global) when global = data.global -> true
          | _ ->
              if mentions typing 0 data.global (quote typing 0 count domain)
              then raise (Error Recursive_field);
              false
        in
        let flag =
          (if visibility = Implicit then 1 else 0)
          lor if recursive then 2 else 0
        in
        Bytes.set flags count (Char.chr flag);
        fields (count + 1)
          (instantiate typing 0 codomain (Neutral (Local count)))
    | Neutral (Constant global) when global = data.global ->
        Bytes.sub_string flags 0 count
    | _ -> raise (Error Constructor_result)
  in
  fields 0 type_

let define_data typing ~level ~constructors =
  ensure_published typing;
  if level < 0 || level >= 1024 then raise (Error Invalid_universe);
  let start = typing.count in
  let data =
    {
      global = start;
      level;
      type_ = Universe level;
      value = Neutral (Constant start);
      constructors = [||];
      complete = false;
    }
  in
  typing.declaring <- true;
  try
    ignore (append_binding typing (Datatype data));
    let rec validate ordinal pending = function
      | [] -> List.rev pending
      | annotation :: rest ->
          tick typing 0;
          if ordinal = 1024 then raise (Resource_exhausted Constructors);
          let type_, fields =
            try
              let universe_level =
                universe typing 0 (infer_value typing 0 [] [] 0 annotation)
              in
              if universe_level > level then raise (Error Constructor_universe);
              let type_ = evaluate typing 0 [] annotation in
              (type_, constructor_fields typing data type_)
            with Error error -> raise (Constructor_error (ordinal, error))
          in
          let global = typing.count in
          let constructor =
            {
              global;
              datatype = start;
              ordinal;
              type_;
              value = Neutral (Constant global);
              fields;
            }
          in
          ignore (append_binding typing (Constructor constructor));
          validate (ordinal + 1) (constructor :: pending) rest
    in
    let checked = validate 0 [] (constructors start) in
    data.constructors <- Array.of_list checked;
    data.complete <- true;
    typing.declaring <- false;
    ( start,
      List.map (fun (constructor : constructor) -> constructor.global) checked
    )
  with error ->
    for index = start to typing.count - 1 do
      typing.bindings.(index) <- None
    done;
    typing.count <- start;
    typing.declaring <- false;
    raise error

let error_message = function
  | Unbound_variable _ -> "unbound de Bruijn variable"
  | Unknown_global _ -> "unknown or unchecked global"
  | Expected_type -> "expected a type"
  | Cannot_infer_lambda -> "a lambda requires an expected function type"
  | Not_a_function -> "expected a function"
  | Visibility_mismatch -> "explicit and implicit arguments do not match"
  | Type_mismatch -> "type mismatch"
  | Invalid_universe -> "universe level is outside the supported range"
  | Expected_datatype -> "expected a checked datatype"
  | Expected_constructor -> "expected a checked constructor"
  | Constructor_result -> "constructor result must be its datatype"
  | Constructor_universe -> "constructor fields exceed the datatype universe"
  | Recursive_field -> "only direct recursive datatype fields are supported"
  | Opaque_global -> "datatypes and constructors have no unfolding definition"
  | Branch_count -> "eliminator branches do not match the datatype constructors"
