-- | A last phrase and the dashed line (G4b steps 1 and 3), and a label in
-- | a gap the fit widens (step 4), with the fixed metric and the
-- | fixtures' settings, their text gap widened where named.
-- |
-- | With a font descending 2000, the dashed line under "sin"'s heavy
-- | line stands at the second depth: 2000 - 400 + 100 + 1120 + 363 =
-- | 3183, past 75 + 1680 = 1755, its lower edge at 3183 + 38 = 3221. A
-- | phrase of sixty letters is drawn there, and stands joined as it
-- | stands alone.
-- |
-- | A last phrase is lengthened only if its slant, tail included, ends
-- | above the dashed line's lower edge (ruling R19). Its tail runs 728 /
-- | 56 = 13 steps past its junction. With code points advancing 100 and
-- | a text gap of 10000, as the review's finding F1 (my6i49p4-78o0tv)
-- | drew them:
-- |
-- | - descending 21500, the dashed line stands 21500 - 10000 + 100 + 1120
-- |   + 9963 = 22683 down, its lower edge at 22721, the first lattice
-- |   step at or below it the 406th, 22736 down. "a b" alone turns above
-- |   that step and its slant ends past the edge: joined, it stands as it
-- |   stands alone, though its junction lies above the edge;
-- | - descending 22000, the lower edge lies at 23221, its step the
-- |   415th, 23240 down. "a b" alone ends above the edge, so joined it
-- |   turns at the 415th step, and its slant ends at the 428th, 428 × 33
-- |   = 14124 across and 428 × 56 = 23968 down. Its object "b" moves
-- |   with the slant's end, from where it stands as "a b" alone.
-- |
-- | Each comparison of the object's places first requires "b" drawn in
-- | both drawings.
-- |
-- | Two x's whose fit widens their gaps to 2287 leave 2287 - 1940 = 347
-- | of room, an odd amount: each x starts 980 + 173 = 1153 right of the
-- | slant before it, half the room rounded down, and the drawing is
-- | clear.
module Test.Features.LayoutCoordinatedDeep
  ( layoutCoordinatedDeepSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe, isJust)
import Data.String as String
import Domain.Diagram (Branch, Diagram)
import Domain.Geometry (fromInt)
import Domain.TextMetrics (Length, mkLength, noLength)
import Effect.Aff (Aff)
import Features.Layout (Crossed)
import Features.Layout.Style (Style)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CoordinatedLast
  ( Hung
  , alone
  , hungIn
  , joined
  , narrow
  , objectFrom
  , phraseOf
  , recordedAsDrawn
  , slantTops
  , understoodGroup
  , Vector
  , vectorAt
  , withSettings
  , withStyle
  )
import Test.CoordinationChecks (coordinatedFaults)
import Test.CoordinationLayout (checkedOf)
import Test.Deferred (deferred)
import Test.DrawingShapes (labelOf)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutCoordinatedDeepSpec ∷ Spec Unit
layoutCoordinatedDeepSpec =
  describe "Features.Layout, a last phrase and a widened gap" do
    it "leaves a last phrase whose tail passes the dash's edge as it is" $
      deferred \_ → withWide 21500 \style → do
        map (reachOf 22721 22736) (hungIn style "a" (alone short))
          `shouldEqual` Just { slantPastEdge: true, junctionAboveStep: true }
        hungIn style "a" (joined short) `shouldEqual`
          hungIn style "a" (alone short)
        bothDrawn (objectFrom style "a" "b") short `shouldEqual` true
        objectFrom style "a" "b" (joined short) `shouldEqual`
          objectFrom style "a" "b" (alone short)
        recordedAsDrawn style "a" (joined short) `shouldEqual` Right true
    it "lengthens a last phrase ending above the dash's edge, to its step" $
      deferred \_ → withWide 22000 \style → do
        map (_.slantPastEdge <<< reachOf 23221 23240)
          (hungIn style "a" (alone short))
          `shouldEqual` Just false
        map _.end (hungIn style "a" (joined short)) `shouldEqual` Just
          { x: BigInt.fromInt 14124, y: BigInt.fromInt 23968 }
        bothDrawn (objectFrom style "a" "b") short `shouldEqual` true
        objectFrom style "a" "b" (joined short) `shouldEqual`
          ( shifted <$> objectFrom style "a" "b" (alone short) <*> map _.end
              (hungIn style "a" (alone short))
          )
        recordedAsDrawn style "a" (joined short) `shouldEqual` Right true
    it "leaves a drawn last phrase as it is, its junction below the dash" $
      deferred \_ → withStyle (narrow { descent = descending 2000 }) \style →
        do
          let long = phraseOf sixty "b"
          map ((_ >= edge) <<< _.end.y) (hungIn style sixty (alone long))
            `shouldEqual` Just true
          hungIn style sixty (joined long) `shouldEqual`
            hungIn style sixty (alone long)
          bothDrawn (objectFrom style sixty "b") long `shouldEqual` true
          objectFrom style sixty "b" (joined long) `shouldEqual`
            objectFrom style sixty "b" (alone long)
          recordedAsDrawn style sixty (joined long) `shouldEqual` Right true
    it "centers each x in the odd room its widened gap leaves, at 1153" $
      deferred \_ → withStyle referenceMetrics \style →
        case checkedOf style understoodGroup of
          Left reason → fail reason
          Right checked → do
            fromSlants checked `shouldEqual` map BigInt.fromInt [ 1153, 1153 ]
            coordinatedFaults referenceMetrics fixtureSettings.textGap checked
              `shouldEqual` []
  where
  short = phraseOf "a" "b"
  sixty = String.joinWith "" (Array.replicate 60 "a")
  edge = BigInt.fromInt 3221

-- | A font's descent below the base.
descending ∷ Int → Length
descending depth = fromMaybe noLength (mkLength (fromInt depth))

-- | The check run with code points advancing 100, the font descending as
-- | given, at the fixtures' settings with a text gap of 10000.
withWide ∷ Int → (Style → Aff Unit) → Aff Unit
withWide depth = withSettings
  (fixtureSettings { textGap = fromInt 10000 })
  (narrow { descent = descending depth })

-- | Whether the object is found both where the phrase stands joined and
-- | where it stands alone, so that comparing the two places compares
-- | something (my6llyls-uyi52h F4).
bothDrawn ∷ (Diagram → Maybe Vector) → Branch → Boolean
bothDrawn objectIn phrase =
  isJust (objectIn (joined phrase)) && isJust (objectIn (alone phrase))

-- | Whether a slant, hung as given, ends at or below the dashed line's
-- | lower edge given, and turns into its horizontal above the lattice
-- | point given, its tail of 13 steps, 728, before the slant's end.
reachOf
  ∷ Int → Int → Hung → { slantPastEdge ∷ Boolean, junctionAboveStep ∷ Boolean }
reachOf edge step hung =
  { slantPastEdge: hung.end.y >= BigInt.fromInt edge
  , junctionAboveStep: hung.end.y - BigInt.fromInt 728 < BigInt.fromInt step
  }

-- | Where the object given, measured from its slant's top as "a b" hangs
-- | alone, stands when the slant ends at (14124, 23968) instead of the
-- | end given: moved with the slant's end, as its junction moves.
shifted ∷ Vector → Vector → Vector
shifted object end =
  { x: object.x + BigInt.fromInt 14124 - end.x
  , y: object.y + BigInt.fromInt 23968 - end.y
  }

-- | How far right of the slant before it each x starts, left to right.
fromSlants ∷ Crossed → Array BigInt
fromSlants checked = Array.zipWith (-) starts (slantTops checked)
  where
  starts = Array.sort (map startOf (Array.filter isX labels))
  labels = Array.mapMaybe labelOf checked.drawing.primitives
  isX label = label.text == "x"
  startOf label = (vectorAt label.start).x
