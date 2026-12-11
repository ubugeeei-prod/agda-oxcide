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
  (* Agda's errors: agx rejects what they report. *)
  | AbstractInLetBindings | CoInfectiveImport | ConstructorDoesNotFitInData
  | CoverageIssue | HiddenNotInArgumentPosition | InfectiveImport
  | InstanceNotInArgumentPosition | InvalidCharacterLiteral | MacroInLetBindings
  | MissingDataDeclaration | MissingDefinitions | NotAllowedInMutual
  | NotStrictlyPositive | OverlappingTokensWarning | PragmaCompiled
  | RewriteAmbiguousRules | RewriteMaybeNonConfluent | RewriteMissingRule
  | RewriteNonConfluent | SafeFlagEta | SafeFlagInjective
  | SafeFlagNoCoverageCheck | SafeFlagNonTerminating | SafeFlagNoPositivityCheck
  | SafeFlagNoUniverseCheck | SafeFlagPolarity | SafeFlagPostulate
  | SafeFlagPragma | SafeFlagTerminating | SafeFlagWithoutKFlagPrimEraseEquality
  | TerminationIssue | TooManyArgumentsToSort | TopLevelPolarity
  | UnsolvedConstraints | UnsolvedInteractionMetas | UnsolvedMetaVariables ->
      Decided
  (* Reported by [Declaration_warnings] from the syntax of each block. *)
  | EmptyAbstract | EmptyPrivate | EmptyInstance | EmptyMutual | EmptyPostulate
  | EmptyPrimitive | EmptyGeneralize | EmptyField | EmptyMacro | EmptyWhere
  | HiddenGeneralize | UselessAbstract | UselessPrivate | UselessInstance
  | OpenImportAbstract | OpenImportPrivate | UnknownNamesInFixityDecl ->
      Decided
  (* Reported when an instance is registered, and refused for instance
     constructors and fields. *)
  | InstanceWithExplicitArg | WrongInstanceDeclaration -> Decided
  (* Reported when a clause's variables are named, at its leaf or absurd
     split. *)
  | PatternShadowsConstructor -> Decided
  (* Reported at a leaf whose clause is not exact; CATCHALL is refused. *)
  | CoverageNoExactSplit -> Decided
  (* agx rejects a clause that no case reaches. Its case tree reaches other
     clauses than Agda's only when a literal split meets a dot pattern,
     which is refused there. *)
  | UnreachableClauses -> Decided
  (* [Declaration_warnings] reports opaque blocks without effect and what
     they do not affect; an unfolding clause reports a transparent name.
     agx rejects a wrong name in an unfolding clause and an opaque or
     abstract definition without a type signature. *)
  (* agx rejects a record expression or update with a repeated or unknown
     field. A record built from modules is refused in
     [Declaration_warnings]. *)
  | DuplicateFields | TooManyFields -> Decided
  | NotAffectedByOpaque | UselessOpaque | UnfoldTransparentName
  | UnfoldingWrongName | MissingTypeSignatureForOpaque ->
      Decided
  (* Reported when a directive is applied. agx rejects a directive that
     names what the module does not export, which Agda only warns about. *)
  | DuplicateUsing | UselessHiding | FixityInRenamingModule | ModuleDoesntExport
    ->
      Decided
  (* Agda fixes the relevance only of constructors, which
     [Declaration_warnings] refuses. *)
  | FixingRelevance -> Decided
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
  | ClashesViaRenaming -> Around [ "renaming" ]
  | UselessPublic -> Around [ "public" ]
  | IllformedAsClause -> Around [ "as" ]
  | InlineNoExactSplit -> Around (pragmas [ "INLINE" ])
  | InstanceArgWithExplicitArg | InstanceNoOutputTypeName ->
      Around [ instance_braces ]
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
  (* A misplaced OPTIONS pragma is reported; Agda finds other pragmas useless
     where they are scope checked or checked. *)
  | UselessPragma ->
      Around
        (pragmas
           [
             "CATCHALL";
             "COMPILE";
             "STATIC";
             "INJECTIVE_FOR_INFERENCE";
             "NOT_PROJECTION_LIKE";
             "INLINE";
             "NOINLINE";
             "OVERLAPPABLE";
             "OVERLAPPING";
             "OVERLAPS";
             "INCOHERENT";
             "ETA";
             "DISPLAY";
             "WARNING_ON_USAGE";
             "BUILTIN";
             "TERMINATING";
             "NON_TERMINATING";
             "MEASURE";
             "NO_TERMINATION_CHECK";
             "NO_POSITIVITY_CHECK";
           ])
  | UserWarning -> Around (pragmas [ "WARNING_ON_USAGE" ])
  | InvalidDisplayForm | UnusedVariablesInDisplayForm ->
      Around (pragmas [ "DISPLAY" ])
  | RewritesNothing -> Around [ "rewrite" ]
  | WithClauseProjectionFixityMismatch -> Around [ dot ]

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
    (* A dot inside a qualified name follows a name directly. *)
    | Dot when index = 0 || Lex.kind tokens (index - 1) <> Name -> add dot index
    | Left_instance -> add instance_braces index
    | Left_brace when Lex.kind tokens (index + 1) = Left_brace ->
        add instance_braces index
    | Left_paren when Lex.kind tokens (next (index + 1)) = Right_paren ->
        add absurd index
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
