-- | A slot with a compound appositive (notation reference 2.17; P2-T05b
-- | rulings 3 and 4): the noun's words and branches, measured as any
-- | slot's, then the appositive, a fork measured as any fork's
-- | (`Features.Layout.Fork`), in its large parentheses
-- | (`Features.Layout.Parentheses`), moved along the line by the least
-- | distance at which "(" stands no earlier than the end of the noun's
-- | stretch and everything the appositive draws lies an em / 16 after
-- | everything the noun's words and branches draw, in every band both
-- | occupy: Kennedy's fit ("Drawing Trees", 1996), as P2-T05 places a
-- | simple appositive, so that the appositive moves right when the noun's
-- | branches need room and the noun never moves.
-- |
-- | Whoever draws the line reads its topology from the parts: the line
-- | runs from the noun's stretch through "(" and along the merged segment
-- | to the opening apex; the fork's gap leaves it undrawn from there to
-- | the closing apex, where it resumes, or, with no closing apex, to the
-- | body's far end; and the stretch ends at the closing apex, or at the
-- | opening one, so that a line with nothing after it ends there and a
-- | phrase's horizontal ends at the opening apex. The curves are shapes
-- | of the appositive's extent, so every later fit keeps clear of them.
-- |
-- | ")" stands first where ruling 3 puts it, then moves right, by
-- | Kennedy's fit against everything the fork draws, until its curve
-- | clears every label and stroke of the appositive by an em / 16 (the
-- | owner's session ruling R1), so that it never crosses words that reach
-- | past the conjunct lines; where nothing does, it does not move.
-- |
-- | Rays (P3-T02a ruling 3): every fit here keeps each side's shapes out
-- | of the other's rays and their shelves apart (`Domain.Reserve`,
-- | `fitClear`), so ")" moves on past a ray of the fork, and the
-- | appositive past one of the noun's. "(" does not move: a curve of it
-- | that meets a ray of the fork, or the fork a ray of it, is refused by
-- | name (`Features.Layout.Reserved`).
module Features.Layout.Apposed
  ( ApposedParts
  , SlotMeasures
  , slotWithGaps
  , apposedLine
  , apposedParts
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Diagram (Fork, Slot)
import Domain.Diagram.Appositive (compoundOf)
import Domain.Fragment (Anchors, Fragment, overlayAll, shift)
import Domain.Geometry (Offset(..), Point(..), Units, negateUnits)
import Domain.Reserve (fitClear)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Reserved (overlayClear)
import Features.Layout.Fork (ForkParts)
import Features.Layout.ForkOutline (movedOutline)
import Features.Layout.Line (Gap, Measured)
import Features.Layout.Precision (Precision, appositivePrecision)
import Features.Layout.Parentheses
  ( Bracket(..)
  , Chord
  , chordsOf
  , parenthesis
  , parenthesisFragment
  )
import Features.Layout.Slot (SlotParts, movedSlot)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | The slot as a slot's parts, and the stretches of its line not drawn.
type ApposedParts = { parts ∷ SlotParts, gaps ∷ Array Gap }

-- | How the caller (`Features.Layout.Branch`) measures a slot's noun with
-- | its line's left end at a point, and a fork at a precision with its
-- | apex at the origin, measured in place at the height given if it holds
-- | coordinated modifiers; the slot's precision; and the style.
type SlotMeasures =
  { noun ∷ Point → Slot → Either LayoutFailure SlotParts
  , fork ∷ Precision → Units → Fork → Either LayoutFailure ForkParts
  , precision ∷ Precision
  , style ∷ Style
  }

-- | The placement a refusal names when a parenthesis meets a ray.
parenthesized ∷ String
parenthesized = "a parenthesis around a compound appositive"

-- | The slot with its line's left end at the point, and the stretches of
-- | its line it leaves undrawn: none, and measured as before, for a slot
-- | with no compound appositive; for one with, its noun, then its fork
-- | at the share of the steps after the noun's branches, moved to the
-- | point, and the two placed (`apposedParts`).
slotWithGaps
  ∷ SlotMeasures → Point → Slot → Either LayoutFailure ApposedParts
slotWithGaps measures at slot = case compoundOf slot of
  Just fork → apposedAt measures at slot fork
  Nothing → plainAt measures at slot

-- | A slot's measuring as a line's.
apposedLine
  ∷ Either LayoutFailure ApposedParts → Either LayoutFailure Measured
apposedLine found = lineOf <$> found
  where
  lineOf apposed =
    { fragment: apposed.parts.fragment
    , gaps: apposed.gaps
    , words: Just apposed.parts.words.bounds
    , branches: apposed.parts.branches
    }

-- | The noun, then the appositive's fork in its parentheses, on the same
-- | line, the fork's merged segment starting at x = 0 where it was
-- | measured. A fork with no opening apex, which no appositive has, would
-- | stand with no parentheses, its left end in place of "(".
apposedParts
  ∷ Style → SlotParts → ForkParts → Either LayoutFailure ApposedParts
apposedParts style noun fork = placedAfter style noun fork opening
  <$> overlayClear style parenthesized fork.parts.fragment.anchors
    (NonEmptyArray.cons' fork.parts.fragment (maybe [] curvesOf chords))
  where
  chords = chordsOf style fork.outline
  opening = maybe (xOf fork.parts.fragment.anchors.left) (_.opening.x) chords
  curvesOf found =
    [ curveOn style LeftParenthesis found.opening
    , clearOf style fork.parts.fragment
        (curveOn style RightParenthesis found.closing)
    ]

-- | ")" moved right, if it must be, until its curve clears everything the
-- | fork draws by an em / 16 in every band both occupy (Kennedy's fit;
-- | the owner's session ruling R1), and the fork's rays: words, slants
-- | or rays that reach past the conjunct lines push it on, and where
-- | nothing does it stays where ruling 3 stands it.
clearOf ∷ Style → Fragment → Fragment → Fragment
clearOf style fork closing = shift (max mempty pushed) closing
  where
  pushed = fromMaybe mempty
    (fitClear (sixteenthOfEm (settingsOf style)) fork closing)

-- | A slot with no compound appositive, measured as before, nothing
-- | undrawn.
plainAt ∷ SlotMeasures → Point → Slot → Either LayoutFailure ApposedParts
plainAt measures at slot = noGaps <$> measures.noun at slot

apposedAt
  ∷ SlotMeasures → Point → Slot → Fork → Either LayoutFailure ApposedParts
apposedAt measures (Point point) slot fork = do
  noun ← measures.noun (Point point) slot
  found ← measures.fork (appositivePrecision measures.precision slot) point.y
    fork
  apposedParts measures.style noun (movedFork measures.style point found)

-- | The fork moved from the origin to the point, its extents built anew
-- | where it then stands.
movedFork ∷ Style → { x ∷ Units, y ∷ Units } → ForkParts → ForkParts
movedFork style point found =
  { parts: movedSlot style (Offset point) found.parts
  , gaps: map (movedGap point.x) found.gaps
  , outline: movedOutline (Offset point) found.outline
  }

noGaps ∷ SlotParts → ApposedParts
noGaps parts = { parts, gaps: [] }

-- | The parenthesis on the chord, as a fragment.
curveOn ∷ Style → Bracket → Chord → Fragment
curveOn style bracket chord =
  parenthesisFragment style (parenthesis style bracket chord)

-- | The appositive, its fork and curves, moved after the noun, with the
-- | noun as a slot's parts and the fork's gaps moved with it.
placedAfter ∷ Style → SlotParts → ForkParts → Units → Fragment → ApposedParts
placedAfter style noun fork opening appositive =
  { parts:
      { fragment: overlayAll (joined noun.fragment.anchors moved.anchors)
          (NonEmptyArray.cons' noun.fragment [ moved ])
      , words: noun.words
      , branches: Array.snoc noun.branches moved
      }
  , gaps: map (movedGap distance) fork.gaps
  }
  where
  distance = distanceAfter style noun.fragment appositive opening
  moved = shift distance appositive

-- | The least distance at which "(" stands at or past the end of the
-- | noun's stretch and the appositive fits an em / 16 after the noun,
-- | each clear of the other's rays.
distanceAfter ∷ Style → Fragment → Fragment → Units → Units
distanceAfter style noun appositive opening = maybe floor (max floor)
  (fitClear (sixteenthOfEm (settingsOf style)) noun appositive)
  where
  floor = xOf noun.anchors.right <> negateUnits opening

-- | The noun's stretch's left end and first mark, the appositive's right
-- | end and last mark, and both's attachments.
joined ∷ Anchors → Anchors → Anchors
joined noun appositive =
  { left: noun.left
  , right: appositive.right
  , attachments: noun.attachments <> appositive.attachments
  , marked: { first: noun.marked.first, last: appositive.marked.last }
  }

movedGap ∷ Units → Gap → Gap
movedGap distance gap = { from: gap.from <> distance, to: gap.to <> distance }

xOf ∷ Point → Units
xOf (Point point) = point.x
