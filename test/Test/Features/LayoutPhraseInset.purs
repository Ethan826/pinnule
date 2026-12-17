-- | How far right of the junction a phrase's object starts (P2-T03 ruling
-- | 3, review round 1, F1). The object's words stand the text gap above
-- | the horizontal and their descenders reach below it, so beside a slant
-- | that runs on past the junction (the overshoot, and past the legs of
-- | the phrase's later adverbs) they clear its stroke only across it.
-- | With the fixed metric, the reference settings at 1600 and a word
-- | padding of 1: the words' lower-left corner, d right of the junction
-- | and 320 - 175 = 145 below it, lies (-4 d + 3 × 145) / 5 across the
-- | slant, and must lie an em / 16 (100) beyond the light stroke's half
-- | width (37.5): 112 d ≥ 66 × 132 + 65 × 75 + 130 × 100 = 26587, so d = 238,
-- | the least; at 237 the margin fails. "Birds fly over hills." drawn so
-- | passes the clearance oracle, and its words clear the slant as drawn,
-- | overshoot included.
module Test.Features.LayoutPhraseInset (layoutPhraseInsetSpec) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Geometry (Offset(..), Units, displace, fromInt)
import Domain.Primitive (Drawing)
import Effect.Aff (Aff)
import Features.Layout.Style (Settings, settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.LayoutFixtures (drawn)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (referenceMetrics)
import Test.Overlap (strokeRectangle)
import Test.PhraseAnalyses (birdsOverHills)
import Test.PhraseChecks
  ( clearBy
  , horizontalOf
  , movedLabel
  , objectOn
  , stepsAlong
  , textPolygon
  , xOf
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutPhraseInsetSpec ∷ Spec Unit
layoutPhraseInsetSpec = describe "Features.Layout, a phrase's object inset" do
  it "draws Birds fly over hills. with a word padding of 1, clear"
    $ deferred \_ →
        case drawn (narrowSettings unit) birdsOverHills of
          Right [ drawing ] → do
            clearanceFaults referenceMetrics (narrowGap unit) drawing
              `shouldEqual` []
            drawnSlantClear drawing `shouldEqual` Just true
          outcome → unexpected outcome
  it "starts the object 238 right of the junction, the least clear across"
    $ deferred \_ →
        case drawn (narrowSettings unit) birdsOverHills of
          Right [ drawing ] → do
            insetOf drawing `shouldEqual` Just (BigInt.fromInt 238)
            acrossMargins drawing `shouldEqual` Just [ true, false ]
          outcome → unexpected outcome

-- | The reference settings at 1600 with a word padding of 1, made when a
-- | check asks for them, not while the module loads.
narrowSettings ∷ Unit → Settings
narrowSettings _ = (settingsAt (fromInt 1600)) { wordPadding = fromInt 1 }

-- | The text gap of `narrowSettings`.
narrowGap ∷ Unit → Units
narrowGap _ = (narrowSettings unit).textGap

-- | Fails, showing the primitives drawn, or why nothing was.
unexpected ∷ ∀ a. Show a ⇒ Either String a → Aff Unit
unexpected outcome = fail (show outcome)

hair ∷ BigInt
hair = BigInt.fromInt 100

-- | How far right of the junction "hills" starts.
insetOf ∷ Drawing → Maybe BigInt
insetOf drawing = do
  preposition ← labelNamed "over" drawing
  horizontal ← horizontalOf (narrowGap unit) drawing preposition
  object ← objectOn (narrowGap unit) drawing horizontal
  pure (xOf object.start - xOf horizontal.from)

-- | Whether "hills" lies an em / 16 from the slant of "over" as drawn,
-- | from its attachment to the end of its overshoot.
drawnSlantClear ∷ Drawing → Maybe Boolean
drawnSlantClear drawing = do
  preposition ← labelNamed "over" drawing
  slant ← ownSlant (narrowGap unit) drawing preposition
  stroke ← strokeRectangle slant
  object ← labelNamed "hills" drawing
  clearBy hair stroke <$> textPolygon referenceMetrics object

-- | Whether "hills" lies an em / 16 across the slant of "over", run on
-- | far past the words so that only the across axis can separate them,
-- | as drawn and one unit to the left.
acrossMargins ∷ Drawing → Maybe (Array Boolean)
acrossMargins drawing = do
  preposition ← labelNamed "over" drawing
  slant ← ownSlant (narrowGap unit) drawing preposition
  line ← strokeRectangle slant { to = displace slant.to (stepsAlong 4000) }
  object ← labelNamed "hills" drawing
  traverse (clearOf line) [ object, movedLabel leftward object ]
  where
  leftward = Offset { x: fromInt (-1), y: fromInt 0 }
  clearOf line label =
    clearBy hair line <$> textPolygon referenceMetrics label
