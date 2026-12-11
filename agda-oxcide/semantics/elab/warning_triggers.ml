(* What can raise a warning that agx does not decide. *)
type trigger =
  (* agx reports it, or Agda cannot raise it in a module that agx checks. *)
  | Decided
  (* Agda raises it only around one of these: a keyword, a pragma written as
     [{-# NAME], or a syntactic mark named below. *)
  | Around of string list
  (* It could arise anywhere. *)
  | Anywhere

let attribute = "@"
let dot = "."
let instance_braces = "{{"
let literal = "literal"
let absurd = "()"
let lone_constructors = "data _"
let pragmas names = List.map (fun name -> "{-# " ^ name) names

let scoped_pragmas =
  pragmas
    [
      "DISPLAY";
      "INLINE";
      "NOINLINE";
      "STATIC";
      "INJECTIVE";
      "INJECTIVE_FOR_INFERENCE";
      "NOT_PROJECTION_LIKE";
      "OVERLAPPABLE";
      "OVERLAPPING";
      "OVERLAPS";
      "INCOHERENT";
      "ETA";
      "COMPILE";
      "REWRITE";
      "WARNING_ON_USAGE";
    ]

let trigger options (warning : Warnings.name) =
  match warning with
  | _ when Warnings.error warning -> Decided
  (* Reported by [Declaration_warnings] from the syntax of each block. *)
  | EmptyAbstract | EmptyPrivate | EmptyInstance | EmptyMutual | EmptyPostulate
  | EmptyPrimitive | EmptyGeneralize | EmptyField | EmptyMacro | EmptyWhere
  | HiddenGeneralize | UselessAbstract | UselessPrivate | UselessInstance
  | OpenImportAbstract | OpenImportPrivate | UnknownNamesInFixityDecl ->
      Decided
  (* Reported when an instance is registered, and refused for instance
     constructors and fields. *)
  | InstanceWithExplicitArg | WrongInstanceDeclaration -> Decided
  (* Raised while reading options, which agx does as Agda does. *)
  | OptionRenamed | WarningProblem -> Decided
  (* Agda 2.8.0 raises no DeprecationWarning; agx reads no library file and
     runs no backend; cubical and erasure primitives are refused; the
     options that can conflict all enable settings that agx refuses. *)
  | DeprecationWarning | LibUnknownField | NoMain | UselessInline
  | CustomBackendWarning | InteractionMetaBoundaries
  | ConfluenceForCubicalNotSupported | FaceConstraintCannotBeHidden
  | FaceConstraintCannotBeNamed | WithoutKFlagPrimEraseEquality
  | ConflictingPragmaOptions ->
      Decided
  (* Raised when injectivity inversion exceeds its depth, which happens only
     in an inversion loop on unsolvable constraints. *)
  | InversionDepthReached -> Decided
  | MisplacedAttributes | UnknownPolarity | UnknownAttribute
  | UnsupportedAttribute | MultipleAttributes
  | AsPatternShadowsConstructorOrPatternSynonym | FixingCohesion
  | FixingPolarity | PlentyInHardCompileTimeMode | UselessTactic ->
      Around [ attribute ]
  | FixingRelevance -> Around [ dot ]
  | EmptyConstructor | InvalidConstructorBlock -> Around [ lone_constructors ]
  | CantGeneralizeOverSorts -> Around [ "variable" ]
  | UselessMacro -> Around [ "macro" ]
  | EmptyRewritePragma | NotARewriteRule | RewriteLHSNotDefinitionOrConstructor
  | RewriteVariablesNotBoundByLHS | RewriteVariablesBoundMoreThanOnce
  | RewriteLHSReduces | RewriteHeadSymbolIsProjectionLikeFunction
  | RewriteHeadSymbolIsTypeConstructor | RewriteHeadSymbolContainsMetas
  | RewriteConstructorParametersNotGeneral
  | RewriteContainsUnsolvedMetaVariables | RewriteBlockedOnProblems
  | RewriteRequiresDefinitions | RewriteDoesNotTargetRewriteRelation
  | RewriteBeforeFunctionDefinition | RewriteBeforeMutualFunctionDefinition
  | ConfluenceCheckingIncompleteBecauseOfMeta | DuplicateRewriteRule ->
      Around (pragmas [ "REWRITE" ])
  | EmptyPolarityPragma | PolarityPragmasButNotPostulates
  | UnknownNamesInPolarityPragmas | TooManyPolarities ->
      Around (pragmas [ "POLARITY" ])
  | InvalidCatchallPragma -> Around (pragmas [ "CATCHALL" ])
  | InvalidCoverageCheckPragma -> Around (pragmas [ "NON_COVERING" ])
  | InvalidNoPositivityCheckPragma -> Around (pragmas [ "NO_POSITIVITY_CHECK" ])
  | InvalidNoUniverseCheckPragma -> Around (pragmas [ "NO_UNIVERSE_CHECK" ])
  | InvalidTerminationCheckPragma ->
      Around
        (pragmas
           [
             "TERMINATING"; "NON_TERMINATING"; "NO_TERMINATION_CHECK"; "MEASURE";
           ])
  | PragmaNoTerminationCheck -> Around (pragmas [ "NO_TERMINATION_CHECK" ])
  | DuplicateRecordDirective ->
      Around
        [
          "eta-equality";
          "no-eta-equality";
          "inductive";
          "coinductive";
          "pattern";
          "constructor";
        ]
  | CoinductiveEtaRecord -> Around [ "coinductive" ]
  | UselessPatternDeclarationForRecord -> Around [ "pattern" ]
  | ShadowingInTelescope | UnknownFixityInMixfixDecl -> Anywhere
  | AbsurdPatternRequiresAbsentRHS -> Around [ absurd ]
  | PatternShadowsConstructor -> Anywhere
  | ClashesViaRenaming | FixityInRenamingModule -> Around [ "renaming" ]
  | DuplicateUsing -> Around [ "using" ]
  | ModuleDoesntExport -> Around [ "using"; "hiding"; "renaming" ]
  | UselessHiding -> Around [ "hiding" ]
  | UselessPublic -> Around [ "public" ]
  | IllformedAsClause -> Around [ "as" ]
  | CoverageNoExactSplit -> Anywhere
  | InlineNoExactSplit -> Around (pragmas [ "INLINE" ])
  | InstanceArgWithExplicitArg | InstanceNoOutputTypeName ->
      Around [ instance_braces ]
  | MissingTypeSignatureForOpaque | NotAffectedByOpaque | UnfoldingWrongName
  | UnfoldTransparentName | UselessOpaque ->
      Around [ "opaque" ]
  | NotInScope -> Around scoped_pragmas
  | UnsupportedIndexedMatch ->
      if Options.cubical_compatible options then Anywhere else Decided
  | OldBuiltin | BuiltinDeclaresIdentifier -> Around (pragmas [ "BUILTIN" ])
  | PragmaCompileErased | PragmaCompileList | PragmaCompileMaybe
  | PragmaCompileUnparsable | PragmaCompileWrong | PragmaCompileWrongName ->
      Around (pragmas [ "COMPILE" ])
  | PragmaExpectsDefinedSymbol ->
      Around (pragmas [ "INJECTIVE_FOR_INFERENCE"; "ETA" ])
  | PragmaExpectsUnambiguousConstructorOrFunction ->
      Around
        (pragmas
           [
             "OVERLAPPABLE";
             "OVERLAPPING";
             "OVERLAPS";
             "INCOHERENT";
             "COMPILE";
             "REWRITE";
           ])
  | PragmaExpectsUnambiguousProjectionOrFunction ->
      Around (pragmas [ "STATIC"; "INJECTIVE"; "NOT_PROJECTION_LIKE" ])
  | UselessPragma -> Anywhere
  (* agx reaches a clause by other splits than Agda only around literal and
     dot patterns. *)
  | UnreachableClauses -> Around [ dot; literal ]
  | UserWarning ->
      Around ("import" :: pragmas [ "WARNING_ON_USAGE"; "WARNING_ON_IMPORT" ])
  | InvalidDisplayForm | UnusedVariablesInDisplayForm ->
      Around (pragmas [ "DISPLAY" ])
  | RewritesNothing -> Around [ "rewrite" ]
  | WithClauseProjectionFixityMismatch -> Around [ dot ]
  | DuplicateFields | TooManyFields -> Around [ "record" ]
  | _ -> Anywhere

let decided warning = trigger Options.default warning = Decided

(* Each mark the source contains, with the first token that has it. *)
let marks tokens =
  let found = ref [] in
  let add mark token =
    if not (List.mem_assoc mark !found) then found := (mark, token) :: !found
  in
  let count = Lex.count tokens in
  let rec next index =
    if index >= count then index
    else if Lex.is_trivia (Lex.kind tokens index) then next (index + 1)
    else index
  in
  for index = 0 to count - 1 do
    match Lex.kind tokens index with
    | Keyword | Name -> (
        let text = Lex.text tokens index in
        add text index;
        match text with
        | "data" when Lex.kind tokens (next (index + 1)) = Underscore ->
            add lone_constructors index
        | _ -> ())
    | Pragma -> (
        let text = Lex.text tokens index in
        let words =
          String.split_on_char ' '
            (String.map
               (function '\n' | '\r' | '\t' -> ' ' | c -> c)
               (if String.length text >= 3 then
                  String.sub text 3 (String.length text - 3)
                else ""))
          |> List.filter (fun word -> word <> "")
        in
        match words with word :: _ -> add ("{-# " ^ word) index | [] -> ())
    | At -> add attribute index
    | Dot -> add dot index
    | Left_instance -> add instance_braces index
    | Left_brace when Lex.kind tokens (index + 1) = Left_brace ->
        add instance_braces index
    | Left_paren when Lex.kind tokens (next (index + 1)) = Right_paren ->
        add absurd index
    | Decimal | String | Character | Natural | Negative -> add literal index
    | _ -> ()
  done;
  !found

let refusal options tokens =
  let mode = Options.warning_mode options in
  if not (Warnings.as_errors mode) then None
  else
    let marks = marks tokens in
    Warnings.fold
      (fun warning found ->
        match found with
        | Some _ -> found
        | None when not (Warnings.fatal mode warning) -> None
        | None -> (
            match trigger options warning with
            | Decided -> None
            | Anywhere -> Some (warning, 0)
            | Around keys ->
                List.find_map
                  (fun key ->
                    Option.map
                      (fun token -> (warning, token))
                      (List.assoc_opt key marks))
                  keys))
      None
