-- | Where the tokens and the written words stand in the sentence the
-- | tokens spell out, in code units from its start (P2-T06 ruling 2). A
-- | piece is a run of characters between separators, whitespace and the
-- | dashes `Features.Validate` splits at; its core is what is left once
-- | `validate`'s punctuation is stripped from both ends, the written
-- | word.
module Features.FromDependencies.Spans
  ( Placed
  , Piece
  , placedTokens
  , piecesOf
  , isSeparator
  ) where

import Prelude

import Data.Array as Array
import Data.String (Pattern(..), split)
import Data.String.CodeUnits as CodeUnits
import Domain.Grammar.Word (whitespace)
import Features.FromDependencies.Nodes (Token)
import Features.FromDependencies.Refusal (Culprit)
import Features.Validate (dashes, punctuation)

-- | A token and the span it covers, from `start` up to `end`.
type Placed =
  { form ∷ String
  , content ∷ Boolean
  , culprit ∷ Culprit
  , start ∷ Int
  , end ∷ Int
  }

-- | A piece's span, and its core's.
type Piece = { start ∷ Int, end ∷ Int, coreStart ∷ Int, coreEnd ∷ Int }

-- | Each token with its span: each starts where the last ended, after
-- | the space that follows it, if one does.
placedTokens ∷ Array Token → Array Placed
placedTokens tokens = Array.zipWith placedAt starts tokens
  where
  starts = Array.cons 0 (Array.scanl advance 0 tokens)
  advance start token = start + CodeUnits.length token.form
    + if token.spaceAfter then 1 else 0
  placedAt start token =
    { form: token.form
    , content: token.content
    , culprit: token.culprit
    , start
    , end: start + CodeUnits.length token.form
    }

-- | The pieces of the text that hold a character, in order.
piecesOf ∷ String → Array Piece
piecesOf text = Array.filter nonEmpty
  (Array.zipWith pieceAt starts parts)
  where
  parts = split (Pattern " ")
    (CodeUnits.fromCharArray (map asSpace (CodeUnits.toCharArray text)))
  starts = Array.cons 0 (Array.scanl afterPart 0 parts)
  afterPart start part = start + CodeUnits.length part + 1
  asSpace character = if isSeparator character then ' ' else character
  nonEmpty piece = piece.end > piece.start

-- | Whether the character separates written words.
isSeparator ∷ Char → Boolean
isSeparator character = Array.elem character (whitespace <> dashes)

-- | The part's span from its start, and its core's.
pieceAt ∷ Int → String → Piece
pieceAt start part =
  { start
  , end: start + Array.length characters
  , coreStart: start + leading
  , coreEnd: start + Array.length characters - trailing
  }
  where
  characters = CodeUnits.toCharArray part
  leading = Array.length (Array.takeWhile isPunctuation characters)
  trailing = Array.length
    (Array.takeWhile isPunctuation (Array.reverse characters))
  isPunctuation character = Array.elem character punctuation
