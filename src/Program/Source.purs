-- | The one path from an input's text to a valid analysis, for `render`
-- | and `check` alike (P2-T06 ruling 4): JSON v2 decoded; or CoNLL-U
-- | decoded (`Format.Conllu`), mapped onto the grammar
-- | (`Features.FromDependencies`) and validated. A failure is a list of
-- | lines: each decoding failure at its line and field, or the refusal
-- | with its code and the word it concerns.
module Program.Source (checkedSource) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Variant (Variant, match)
import Features.FromDependencies
  ( DependencyErrors
  , Refusal
  , culpritText
  , refusalCode
  )
import Features.FromDependencies as FromDependencies
import Features.Validate (ValidAnalysis, ValidationErrors, validate)
import Format.Conllu (ConlluErrors, ConlluFailure, decodeConllu, fieldName)
import Program.Arguments (Source(..))
import Program.Messages (validationLine)
import Program.Render (checkedAnalysis)

-- | The text, written as the source says, checked; or every failure.
checkedSource ∷ Source → String → Either (Array String) ValidAnalysis
checkedSource source text = case source of
  JsonSource → checkedAnalysis text
  ConlluSource → lmap bridgeLines (bridged text)

bridged
  ∷ String
  → Either
      (Variant (ConlluErrors (DependencyErrors (ValidationErrors ()))))
      ValidAnalysis
bridged text =
  decodeConllu text >>= FromDependencies.analysisOf >>= validate

bridgeLines
  ∷ Variant (ConlluErrors (DependencyErrors (ValidationErrors ())))
  → Array String
bridgeLines = match
  { undecodableConllu: map conlluLine <<< NonEmptyArray.toArray
  , refusedDependencies: Array.singleton <<< refusalLine
  , invalidAnalysis: map validationLine <<< NonEmptyArray.toArray
  }

-- | `line 2, HEAD: a word is its own head`.
conlluLine ∷ ConlluFailure → String
conlluLine failure = "line " <> show failure.line <> ", "
  <> fieldName failure.field
  <> ": "
  <> failure.problem

-- | `coordination at 3: "and" has the relation cc: …`.
refusalLine ∷ Refusal → String
refusalLine refusal = refusalCode refusal.kind <> " at "
  <> culpritText refusal.culprit
  <> ": "
  <> refusal.says
