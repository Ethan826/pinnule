-- | A subject's last modifier beside the divider (G4c), drawn with the
-- | fixed metric at 1600 and the reference settings: T = 1120, a heavy
-- | line's half stroke 75, a light one's 38. The window runs from 1064 to
-- | 1344, and the lowered start lies 1512 along a heavy line's slant from
-- | its edge, 1523 along a light one's (`Test.Features.LayoutCloseWindow`
-- | works them). Steps down the slant are 65 long, so the word starts at
-- | the first of them at or past the lowered start.
module Test.Features.LayoutCloseLine (layoutCloseLineSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Diagram (Role(..))
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive (Drawing, Segment)
import Features.Layout.DividerStart (loweredStart)
import Features.Layout.Style
  ( MarkLength(..)
  , Style
  , StyleErrors
  , mkStyle
  , settingsAt
  )
import JS.BigInt (BigInt)
import Test.CloseLineFixtures (crowded, crowdedSlot, inClause, phraseLast)
import Test.Deferred (deferred)
import Test.DescendersLayout (drawnWith, faultsOf, hangingXs, whole)
import Test.Features.LayoutCloseChoice (layoutCloseChoiceSpec)
import Test.LayoutDiagrams (isUpright, segmentsOf)
import Test.LayoutFixtures (laidOut)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | Where a word starts against a lowered start: at or past it, and
-- | less than a step past.
type Start = { atLeast ∷ Boolean, withinAStep ∷ Boolean }

layoutCloseLineSpec ∷ Spec Unit
layoutCloseLineSpec = describe "Features.Layout, the close line" do
  drawnSpec
  layoutCloseChoiceSpec

drawnSpec ∷ Spec Unit
drawnSpec = describe "as drawn" do
  it "stands the divider 1064 from a crowded subject's last slant"
    $ deferred \_ →
        map dividerDistance (drawnWith [] crowded) `shouldEqual`
          Right (Just (whole 1064))
  it "starts the last word at the first step past 1512" $ deferred \_ →
    map (startAgainst "o" 75 (whole 1512)) (drawnWith [] crowded)
      `shouldEqual`
        Right (Just { atLeast: true, withinAStep: true })
  it "lowers only the last branch's word" $ deferred \_ →
    map offsets (drawnWith [] crowded) `shouldEqual` Right
      (Just { m: true, n: true, o: false })
  it "starts a relative clause's subject's word from its light line's edge"
    $ deferred \_ →
        map (startAgainst "o" 38 (whole 1523))
          (drawnWith [] (inClause crowdedSlot))
          `shouldEqual` Right (Just { atLeast: true, withinAStep: true })
  it "starts it from the light edge at every drop from 700 to 780"
    $ deferred \_ →
        -- The heavy edge's start lies about 43 further along than the
        -- light one's, less 11, so at some of these drops a step falls
        -- between the two and the heavy edge puts the word a step late.
        traverse lightStartAt drops `shouldEqual` Right
          (map (const (Just { atLeast: true, withinAStep: true })) drops)
  it "keeps a last phrase's object clear of the next slot" $ deferred \_ → do
    faultsOf [] phraseLast `shouldEqual` Right []
    map closeTaken (drawnWith [] phraseLast) `shouldEqual` Right (Just true)
  where
  offsets drawing = do
    usual ← offsetOf "p" drawing
    m ← offsetOf "m" drawing
    n ← offsetOf "n" drawing
    o ← offsetOf "o" drawing
    pure { m: m == usual, n: n == usual, o: o == usual }

-- | The drops tried, a whole step's worth: a drop 10 deeper moves the
-- | start about 9 further along.
drops ∷ Array Int
drops = Array.range 0 8 <#> \index → 700 + 10 * index

-- | Where the relative clause's subject's last word starts, with the
-- | subject divider dropping the fixed length given, against the
-- | lowered start of a light line in that style.
lightStartAt ∷ Int → Either String (Maybe Start)
lightStartAt drop = do
  style ← lmap show
    ( mkStyle referenceMetrics
        ( (settingsAt (fromInt 1600))
            { subjectDividerDrop = FixedLength (fromInt drop) }
        )
        ∷ Either (Variant (StyleErrors ())) Style
    )
  drawing ← laidOut style (inClause crowdedSlot)
  pure
    ( startAgainst "o" 38 (toBigInt (loweredStart style Secondary))
        drawing
    )

-- | From the last slant hanging from the baseline before the subject
-- | divider to the divider.
dividerDistance ∷ Drawing → Maybe BigInt
dividerDistance drawing = do
  divider ← Array.head (map (xOf <<< _.from) (Array.filter crossing segments))
  last ← maximum (Array.filter (_ < divider) (hangingXs drawing))
  pure (divider - last)
  where
  segments = segmentsOf drawing

-- | Whether the subject's line took the close window: its divider stands
-- | no more than 1344 from its last attachment.
closeTaken ∷ Drawing → Maybe Boolean
closeTaken drawing = (_ <= whole 1344) <$> dividerDistance drawing

crossing ∷ Segment → Boolean
crossing segment = isUpright segment && yOf segment.from < zero
  && yOf segment.to > zero

-- | The word's start along its slant from the line's lower edge, e below
-- | the slant's top, scaled by 65 × 56: 56 (33 dx + 56 dy) - 65² e,
-- | against the start given and one step, 65, past it.
startAgainst ∷ String → Int → BigInt → Drawing → Maybe Start
startAgainst word edge start drawing = do
  offset ← offsetOf word drawing
  let
    along = whole 56 * (whole 33 * offset.x + whole 56 * offset.y)
      - whole (65 * 65 * edge)
  pure
    { atLeast: along >= start * whole (65 * 56)
    , withinAStep: along < (start + whole 65) * whole (65 * 56)
    }

-- | The word's start from its slant's top.
offsetOf ∷ String → Drawing → Maybe { x ∷ BigInt, y ∷ BigInt }
offsetOf word drawing = do
  label ← labelNamed word drawing
  slant ← ownSlant (fromInt 225) drawing label
  pure
    { x: xOf label.start - xOf slant.from
    , y: yOf label.start - yOf slant.from
    }

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
