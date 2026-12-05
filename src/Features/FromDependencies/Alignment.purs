-- | The written words against the parser's tokens, by position (P2-T06
-- | ruling 2). The tokens' forms, joined by a space except after
-- | `SpaceAfter=No`, must give `# text` once runs of whitespace are
-- | collapsed. The sentence is then split as `Features.Validate` splits
-- | it, at whitespace and dashes, and each piece's punctuation is
-- | stripped from its ends as `validate` strips it, leaving the written
-- | word. Each written word must be one token's: that token's form is
-- | the word, or the word and the period after it ("Mr."); a punctuation
-- | token may stand only where `validate` strips characters, and one on
-- | a dash alone separates words ("Blanc—a"). Anything else is refused
-- | at the token.
module Features.FromDependencies.Alignment (alignmentRefusals) where

import Prelude

import Data.Array as Array
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), fromMaybe, isJust)
import Data.Tuple (Tuple(..))
import Data.String (Pattern(..), joinWith, split)
import Data.String.CodeUnits as CodeUnits
import Domain.Grammar.Word (whitespace)
import Features.FromDependencies.Nodes (Token)
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )
import Features.FromDependencies.Spans
  ( Piece
  , Placed
  , isSeparator
  , piecesOf
  , placedTokens
  )

textMismatch ∷ Refusal
textMismatch =
  { kind: TextMismatch
  , culprit: WholeSentence
  , says: "the word forms do not reproduce the text of # text"
  }

-- | The refusals of the alignment: the text not reproduced, refused
-- | once; or each token that stands where no written word allows it.
alignmentRefusals ∷ String → Array Token → Array Refusal
alignmentRefusals text tokens =
  if collapsed text /= collapsed surface then [ textMismatch ]
  else placementRefusals placed pieces
  where
  placed = placedTokens tokens
  pieces = piecesOf surface
  surface = joinWith "" (map spaced tokens)
  spaced token = token.form <> if token.spaceAfter then " " else ""

-- | Each token outside the written words, then each written word's. A
-- | token is found in the piece that starts last at or before it, so the
-- | alignment takes time in proportion to the sentence's length and its
-- | logarithm.
placementRefusals ∷ Array Placed → Array Piece → Array Refusal
placementRefusals placed pieces =
  Array.concatMap (tokenRefusals starts) placed
    <> Array.concatMap (pieceRefusals (tokensByPiece starts placed)) pieces
  where
  starts = Map.fromFoldable (map startOf pieces)
  startOf piece = Tuple piece.start piece

-- | A token that lies in no piece: on separators alone, dropped if it is
-- | punctuation; across a separator, refused.
tokenRefusals ∷ Map Int Piece → Placed → Array Refusal
tokenRefusals starts token =
  outsideRefusals (isJust (pieceOf starts token)) token

-- | The piece that holds the token, if one does.
pieceOf ∷ Map Int Piece → Placed → Maybe Piece
pieceOf starts token = Map.lookupLE token.start starts
  >>= (holding <<< _.value)
  where
  holding piece = if within token piece then Just piece else Nothing

-- | Each piece's tokens, by the piece's start.
tokensByPiece ∷ Map Int Piece → Array Placed → Map Int (Array Placed)
tokensByPiece starts placed =
  Map.fromFoldableWith (<>) (Array.mapMaybe keyed placed)
  where
  keyed token = map (keyAt token) (pieceOf starts token)
  keyAt token piece = Tuple piece.start [ token ]

-- | A token in a piece is judged with the piece; one outside every piece
-- | is dropped as a separator, or refused: punctuation that holds a
-- | character a written word keeps ("—-" in "Birds—-fly") as punctuation,
-- | and a word as text across written words.
outsideRefusals ∷ Boolean → Placed → Array Refusal
outsideRefusals inPiece token
  | inPiece = []
  | onSeparators token && not token.content = []
  | onSeparators token = [ unwritten token ]
  | not token.content = [ keptAsPunctuation token ]
  | otherwise = [ acrossWords token ]

-- | The refusals of one written word's tokens.
pieceRefusals ∷ Map Int (Array Placed) → Piece → Array Refusal
pieceRefusals byPiece piece = judged piece
  { contents: Array.filter _.content inPiece
  , kept: Array.filter (overCore piece) (Array.filter punctuation inPiece)
  }
  where
  inPiece = Array.sortWith _.start
    (fromMaybe [] (Map.lookup piece.start byPiece))
  punctuation token = not token.content

-- | No word in an empty piece; no punctuation over the word; one token
-- | for the word, its form the word.
judged
  ∷ Piece → { contents ∷ Array Placed, kept ∷ Array Placed } → Array Refusal
judged piece found
  | piece.coreStart >= piece.coreEnd = map unwritten found.contents
  | not (Array.null found.kept) = map keptAsPunctuation found.kept
  | otherwise = wordRefusals piece found.contents

-- | One token for the word, its form the word; each other token is
-- | refused as sharing it.
wordRefusals ∷ Piece → Array Placed → Array Refusal
wordRefusals piece contents = case Array.uncons contents of
  Nothing → []
  Just { head, tail }
    | not (Array.null tail) → map sharing tail
    | isWord piece head → []
    | otherwise → [ strippedInForm head ]

within ∷ Placed → Piece → Boolean
within token piece = token.start >= piece.start && token.end <= piece.end

overCore ∷ Piece → Placed → Boolean
overCore piece token =
  token.start < piece.coreEnd && token.end > piece.coreStart

-- | Whether the token's form is the written word, or it and one period
-- | after it.
isWord ∷ Piece → Placed → Boolean
isWord piece token = token.start == piece.coreStart
  && (token.end == piece.coreEnd || abbreviation)
  where
  abbreviation = token.end == piece.coreEnd + 1
    && CodeUnits.takeRight 1 token.form == "."

onSeparators ∷ Placed → Boolean
onSeparators token =
  Array.all isSeparator (CodeUnits.toCharArray token.form)

-- | The text with each run of whitespace one space, trimmed.
collapsed ∷ String → String
collapsed text = joinWith " "
  ( Array.filter (_ /= "")
      ( split (Pattern " ")
          spaced
      )
  )
  where
  spaced = CodeUnits.fromCharArray (map asSpace (CodeUnits.toCharArray text))
  asSpace character
    | Array.elem character whitespace = ' '
    | otherwise = character

unwritten ∷ Placed → Refusal
unwritten token = refusalAt Punctuation token
  (show token.form <> " is not a written word, only punctuation")

keptAsPunctuation ∷ Placed → Refusal
keptAsPunctuation token = refusalAt Punctuation token
  (show token.form <> " is punctuation the written word keeps")

strippedInForm ∷ Placed → Refusal
strippedInForm token = refusalAt Punctuation token
  (show token.form <> " holds punctuation the written word drops")

sharing ∷ Placed → Refusal
sharing token = refusalAt SplitWord token
  ( show token.form <> " shares one written word with another; "
      <> "only a possessive range row joins words"
  )

acrossWords ∷ Placed → Refusal
acrossWords token = refusalAt TextMismatch token
  (show token.form <> " spans more than one written word")

refusalAt ∷ RefusalKind → Placed → String → Refusal
refusalAt kind token says = { kind, culprit: token.culprit, says }
