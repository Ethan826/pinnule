-- | Helpers for the descender layout specs (P2-T04d): diagrams built by
-- | hand, drawn with the fixed metric with descenders and the reference
-- | settings, and the attachments and stretches read back from the
-- | drawing.
module Test.DescendersLayout
  ( ink
  , deepInk
  , subjectOf
  , predicateOf
  , phraseWith
  , drawnWith
  , faultsOf
  , hangingXs
  , relativeXs
  , stretchOf
  , horizontalOf
  , objectSlants
  , figureDepth
  , wordFromLanding
  , centeredReceiving
  , receivingAttachmentClear
  , whole
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Diagram (Branch(..), Diagram, Part(..), Port(..), Role(..))
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive (Drawing, Segment)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CoordinationChecks (dashedFaults)
import Test.CoordinationLayout (checkedOf)
import Test.DrawingChecks (clearanceFaultsWith)
import Test.LayoutDiagrams (clause, isLevel, labelsOf, segmentsOf, slotOf)
import Test.LayoutFixtures (laidOut)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (Ink, descendingMetrics)
import Test.Overlap (strokeRectangle)
import Test.OverlapMargin (apartByFigure)

-- | A character whose ink runs from `left` to `right` from its origin,
-- | 320 down.
ink ∷ String → Int → Int → Tuple String Ink
ink character left right = deepInk character left right 320

-- | A character whose ink runs from `left` to `right` from its origin,
-- | `depth` down.
deepInk ∷ String → Int → Int → Int → Tuple String Ink
deepInk character left right depth = Tuple character { left, right, depth }

-- | A clause whose subject is the word with the modifiers given.
subjectOf ∷ String → Array String → Diagram
subjectOf word modifiers = clause (slotOf word modifiers) (slotOf "v" []) []

-- | A clause whose predicate, the last slot, is the word with the
-- | modifiers given.
predicateOf ∷ String → Array String → Diagram
predicateOf word modifiers = clause (slotOf "s" []) (slotOf word modifiers) []

-- | "v" with "in" and the object given hanging from it, the object with
-- | the modifiers given and the whole phrase with the adverbs given.
phraseWith ∷ String → Array String → Array Branch → Diagram
phraseWith object modifiers adverbs = clause (slotOf "s" [])
  { words: NonEmptyArray.singleton "v"
  , branches:
      [ Phrase
          { role: Secondary
          , preposition: "in"
          , dependents: []
          , object: Plain (slotOf object modifiers)
          , phraseDependents: adverbs
          }
      ]
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
  []

drawnWith ∷ Array (Tuple String Ink) → Diagram → Either String Drawing
drawnWith inks diagram = styleWith inks >>= drawn
  where
  drawn style = laidOut style diagram

-- | The clearance and dashed-line faults of the diagram drawn with the
-- | inks, each oracle told the crossings layout recorded.
faultsOf ∷ Array (Tuple String Ink) → Diagram → Either String (Array String)
faultsOf inks diagram = faultsIn <$> (styleWith inks >>= crossed)
  where
  metrics = descendingMetrics inks
  crossed style = checkedOf style diagram
  faultsIn checked =
    clearanceFaultsWith checked.crossings metrics (fromInt 225)
      checked.drawing
      <> dashedFaults metrics (fromInt 225) checked.crossings checked.drawing

-- | Where each slant hanging from the baseline attaches, left to right.
hangingXs ∷ Drawing → Array BigInt
hangingXs drawing = Array.sort
  (map (xOf <<< _.from) (Array.filter fromBaseline (segmentsOf drawing)))
  where
  fromBaseline segment = yOf segment.from == zero && yOf segment.to > zero
    && xOf segment.to > xOf segment.from

-- | Attachment positions relative to the named level word.
relativeXs ∷ String → Drawing → Maybe (Array BigInt)
relativeXs word drawing = do
  label ← Array.find ((_ == word) <<< _.text) (labelsOf drawing)
  pure (map (_ - xOf label.start) (hangingXs drawing))

-- | The last slot's stretch from the subject divider to the line end.
stretchOf ∷ String → Drawing → Maybe BigInt
stretchOf word drawing = do
  end ← maximum (map rightEnd (Array.filter onBaseline (segmentsOf drawing)))
  start ← Array.find (_.text >>> eq word) (labelsOf drawing)
  divider ← maximum
    (map rightEnd (Array.filter (before start) (segmentsOf drawing)))
  pure (end - divider)
  where
  before label segment = xOf segment.from == xOf segment.to
    && yOf segment.from < zero
    && yOf segment.to > zero
    && xOf segment.from < xOf label.start
  onBaseline segment = isLevel segment && yOf segment.from == zero
  rightEnd segment = max (xOf segment.from) (xOf segment.to)

-- | The level line below the baseline, a phrase's horizontal when the
-- | drawing has one and no leg: where it ends, and where each slant
-- | hanging from it attaches, left to right.
horizontalOf ∷ Drawing → Maybe { end ∷ BigInt, slants ∷ Array BigInt }
horizontalOf drawing = do
  height ← map (yOf <<< _.from) (Array.head below)
  end ← maximum (map rightEnd below)
  pure { end, slants: Array.sort (map (xOf <<< _.from) (hanging height)) }
  where
  segments = segmentsOf drawing
  below = Array.filter belowBaseline segments
  belowBaseline segment = isLevel segment && yOf segment.from > zero
  rightEnd segment = max (xOf segment.from) (xOf segment.to)
  hanging height = Array.filter (hangsFrom height) segments
  hangsFrom height segment = yOf segment.from == height
    && yOf segment.to > height
    && xOf segment.to > xOf segment.from

-- | Where each slant hangs from the phrase's horizontal, relative to the
-- | start of the object's word given.
objectSlants ∷ String → Drawing → Maybe (Array BigInt)
objectSlants word drawing = do
  line ← horizontalOf drawing
  label ← Array.find ((_ == word) <<< _.text) (labelsOf drawing)
  pure (map (_ - xOf label.start) line.slants)

figureDepth ∷ Drawing → Maybe BigInt
figureDepth drawing = map riseOf (Array.find rising (segmentsOf drawing))

wordFromLanding ∷ String → Drawing → Maybe BigInt
wordFromLanding text drawing = do
  side ← Array.find rising (segmentsOf drawing)
  word ← Array.find (_.text >>> eq text) (labelsOf drawing)
  pure (xOf word.start - xOf side.to)

-- | Whether a receiving object of the given advance and one attachment
-- | has both centered on the horizontal, read from the final drawing.
centeredReceiving ∷ String → Int → Drawing → Maybe Boolean
centeredReceiving text advance drawing = do
  side ← Array.find rising segments
  line ← Array.find (receives side) segments
  word ← Array.find (_.text >>> eq text) (labelsOf drawing)
  branch ← Array.find (under line) segments
  let middleTwice = xOf line.from + xOf line.to
  pure
    ( whole 2 * xOf word.start + whole advance == middleTwice
        && whole 2 * xOf branch.from == middleTwice
    )
  where
  segments = segmentsOf drawing
  receives side line = yOf line.from == yOf side.to
    && yOf line.to == yOf side.to
    && xOf line.to > xOf side.to
  under line branch = yOf branch.from == yOf line.from
    && xOf branch.from > xOf line.from
    && yOf branch.to > yOf branch.from

-- | At the reference metric, the modifier has the 784-unit leading
-- | inset from the landing and its stroke keeps the 100-unit gap.
receivingAttachmentClear ∷ String → Drawing → Maybe Boolean
receivingAttachmentClear text drawing = do
  side ← Array.find rising (segmentsOf drawing)
  label ← labelNamed text drawing
  branch ← ownSlant (fromInt 225) drawing label
  sideShape ← strokeRectangle side
  branchShape ← strokeRectangle branch
  pure
    ( xOf branch.from - xOf side.to >= whole 784
        && apartByFigure (whole 100) sideShape branchShape
    )

whole ∷ Int → BigInt
whole = BigInt.fromInt

rising ∷ Segment → Boolean
rising side = run > zero && run * whole 21 == riseOf side * whole 20
  where
  run = xOf side.to - xOf side.from

riseOf ∷ Segment → BigInt
riseOf side = yOf side.from - yOf side.to

styleWith ∷ Array (Tuple String Ink) → Either String Style
styleWith inks = lmap show checked
  where
  checked =
    mkStyle (descendingMetrics inks) (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
