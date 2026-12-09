(* The flat outline of a document: one symbol per declared name, in source
   order. *)

open Wire

let symbols document =
  match Workspace.syntax document with
  | Error error when error.kind = Check.Resource -> resource ()
  | Error _ -> Json.array []
  | Ok syntax ->
      let declarations = Parse.declarations syntax in
      let tokens = Parse.tokens syntax in
      let source = Workspace.source document in
      let remaining = ref (1024 * 1024) in
      let count = ref 0 in
      let pending = ref [] in
      let emit name kind =
        if !count = 1024 then resource ();
        incr count;
        let token = Lex.token tokens name in
        if token.#length > !remaining then resource ();
        remaining := !remaining - token.#length;
        let name =
          Option.get
            (Source.slice source ~start:token.#start ~length:token.#length)
        in
        let symbol =
          object_
            [
              ("name", Json.string name);
              ("kind", Json.int kind);
              ( "location",
                object_
                  [
                    ("uri", Json.string (Workspace.uri document));
                    ("range", range document token.#start token.#length);
                  ] );
            ]
        in
        pending := symbol :: !pending
      in
      (* Functions are 12, datatypes and records 10, constructors 9, fields
         8, and modules 2 in the protocol's symbol kinds. *)
      let rec visit (declaration : Parse.declaration) =
        match declaration.decl with
        | Parse.Signature { names; _ } ->
            List.iter (fun name -> emit name 12) names
        | Parse.Data { name; constructors; _ } ->
            emit name 10;
            List.iter
              (fun (constructor : Parse.declaration) ->
                match constructor.decl with
                | Parse.Signature { names; _ } ->
                    List.iter (fun name -> emit name 9) names
                | Parse.Block (_, inner) ->
                    List.iter
                      (fun (inner : Parse.declaration) ->
                        match inner.decl with
                        | Parse.Signature { names; _ } ->
                            List.iter (fun name -> emit name 9) names
                        | _ -> ())
                      inner
                | _ -> ())
              (Option.value constructors ~default:[])
        | Parse.Record { name; body; _ } ->
            emit name 10;
            List.iter
              (fun (member : Parse.declaration) ->
                match member.decl with
                | Parse.Record_constructor constructor -> emit constructor 9
                | Parse.Block (Parse.Field, fields) ->
                    List.iter
                      (fun (field : Parse.declaration) ->
                        match field.decl with
                        | Parse.Signature { names; _ } ->
                            List.iter (fun name -> emit name 8) names
                        | _ -> ())
                      fields
                | _ -> ())
              (Option.value body ~default:[])
        | Parse.Module { name = Some name; body; _ } ->
            emit name.last 2;
            List.iter visit body
        | Parse.Module { name = None; body; _ } -> List.iter visit body
        | Parse.Block (_, inner) -> List.iter visit inner
        | _ -> ()
      in
      List.iter visit declarations;
      Json.array (List.rev !pending)
