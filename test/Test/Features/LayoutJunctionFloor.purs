-- | The exact pass's junction search keeps the floor (P2-T04 review
-- | round 2, F1; owner ruling R2 (a)): measuring a phrase exactly may
-- | raise a nested fork's rise, and so the least step its junction may
-- | take, above the step the rough pass found. Given that step, 1500, and
-- | a floor of 2000, the search must not accept 1500 although every
-- | margin holds there, but start from the floor.
module Test.Features.LayoutJunctionFloor (layoutJunctionFloorSpec) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Variant (Variant)
import Domain.Diagram (Role(..))
import Domain.Geometry (Offset(..), Point(..), Units, displace, fromInt, times)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Junction (Drawn, JunctionInput, junctionPartsAt)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Features.Layout.TextBox (TextSize)
import Test.Deferred (deferred)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutJunctionFloorSpec ∷ Spec Unit
layoutJunctionFloorSpec = describe "Features.Layout.Junction, the floor" do
  it "starts the exact pass at the floor, not at a cached step above it"
    $ deferred \_ →
        either fail found (referenceStyle unit)
  where
  found style = map _.steps (searchedFrom style)
    `shouldEqual` Right (fromInt floorSteps)

type Refusal = Variant (StyleErrors ())

-- | The step the rough pass found, and the floor the exact pass sets.
cachedSteps ∷ Int
cachedSteps = 1500

floorSteps ∷ Int
floorSteps = 2000

-- | The reference style, built when the test runs.
referenceStyle ∷ Unit → Either String Style
referenceStyle _ = lmap show
  (mkStyle referenceMetrics (settingsAt (fromInt 1600)) ∷ Either Refusal Style)

-- | The search from the cached step, with the floor in its input.
searchedFrom ∷ Style → Either Unit Drawn
searchedFrom style = junctionPartsAt style input measured (fromInt cachedSteps)
  where
  measured = { measuredAt: Right <<< drawnAt, drawnOf: identity }

input ∷ JunctionInput
input =
  { attachment: origin
  , role: Secondary
  , support: UnderWords Primary
  , preposition: sized 2
  , object: sized 5
  , moves: true
  , floor: fromInt floorSteps
  }

-- | What a phrase draws with its junction at a step: its object's words
-- | an inset right of the junction, its horizontal a long way on, and
-- | its slant turning there; every margin holds at any step this deep.
drawnAt ∷ Units → Drawn
drawnAt steps =
  { steps
  , junction
  , slantEnd: junction
  , end: displace junction (Offset { x: fromInt horizontal, y: fromInt 0 })
  , wordsAt: fromInt inset
  }
  where
  junction = displace origin
    (Offset { x: times 3 steps, y: times 4 steps })

-- | The horizontal's length and the words' inset, in units.
horizontal ∷ Int
horizontal = 20000

inset ∷ Int
inset = 400

-- | The fixed metric's size at 1600 (`Test.Metrics`) of a word of the
-- | code points given: 960 a code point, ascent 1280, descent 320.
sized ∷ Int → TextSize
sized codePoints =
  { advance: fromInt (codePointAdvance * codePoints)
  , ascent: fromInt ascent
  , descent: fromInt descent
  }
  where
  codePointAdvance = 960
  ascent = 1280
  descent = 320

origin ∷ Point
origin = Point { x: fromInt 0, y: fromInt 0 }
