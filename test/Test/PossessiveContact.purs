-- | Where the "whose" leg meets its slant (P3-T02c, owner ruling R8): at
-- | the slant's middle when the leg from there clears the word's
-- | descender ink; otherwise at the nearest lattice point between the
-- | slant's ends that clears, the upper of two as near; and where none
-- | clears, at the slant's foot. `Test.PossessiveContactReader` reads the
-- | rule from the drawing and the clearance oracle alone.
-- |
-- | The cases: a word of descenders in EB Garamond ("gyp" where "whose"
-- | would stand), whose leg leaves the middle; D12 with the fixed metric
-- | and one invented box of ink, from far above the slant's top to the
-- | furthest point along the word that the oracle lets a leg from the
-- | foot pass, which blocks every point between the ends; D12 with a box
-- | under the middle that leaves the nearest clear points as near above
-- | and below; and the reader itself, which fails a contact that passes
-- | a nearer clear point.
module Test.PossessiveContact (possessiveContactSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Geometry (Point, Units, fromInt)
import Domain.Grammar (Analysis)
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.Metrics (Ink, descendingMetrics)
import Test.PossessiveAdverbAnalyses (unhappyIsTheMan, whoseOn)
import Test.PossessiveContactReader
  ( Found
  , contactFaults
  , foundIn
  , inkFaults
  , movedBy
  , nearerFault
  , stepOf
  , stepsFrom
  )
import Test.PossessiveDrawn (middleOf)
import Test.RelativeBuilders (analysisOf, clauseOf, clauseOn, partOf, single)
import Test.RelativeConnectors (connectorFaultsOf)
import Test.RelativeDrawn (x, y)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

possessiveContactSpec ∷ Spec Unit
possessiveContactSpec =
  describe "Features.Layout, where the \"whose\" leg meets its slant (R8)" do
    it "meets the nearest clear point under \"gyp\" in EB Garamond"
      $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
          either fail (offMiddle metrics (garamondSettings unit).textGap)
            (drawnAll style boyGypKite >>= foundIn "gyp")
    it "meets the foot where ink blocks every point between the ends"
      $ deferred \_ → either fail atFoot (blockedToFoot unit)
    it "meets the upper of two clear points as near the middle"
      $ deferred \_ → either fail upperOfTwo (tiedAround unit)
    it "meets D12's middle with no ink, by the same reading" $ deferred \_ →
      either fail atMiddle (styleWith [] >>= foundWith)
    it "reports a contact that passes a nearer clear point" $ deferred \_ →
      -- The plain D12 moved off its middle: the middle is nearer and
      -- clear, so the reader itself fails a contact below it.
      either fail belowMiddle (styleWith [] >>= foundWith)
  where
  plainMetrics = descendingMetrics []
  atMiddle found = do
    found.leg.to `shouldEqual` middleOf found.slant
    faultless plainMetrics (fixedGap unit) found
  belowMiddle found =
    Array.filter (eq (passedMiddle found))
      (contactFaults plainMetrics (fixedGap unit) (lowered found))
      `shouldEqual` [ passedMiddle found ]
  passedMiddle found = nearerFault (stepOf found + 1) (stepOf found)
  lowered found = found
    { leg = movedBy 1 found.leg, connector = movedBy 1 found.connector }

-- | That the contact is off the slant's middle and its foot, that no
-- | nearer point clears, and that the drawing has no fault.
offMiddle ∷ TextMetrics → Units → Found → Aff Unit
offMiddle metrics textGap found = do
  (found.leg.to == middleOf found.slant) `shouldEqual` false
  (found.leg.to == found.slant.to) `shouldEqual` false
  faultless metrics textGap found

-- | That the contact is the slant's foot, that no point between the ends
-- | clears, and that the drawing has no fault.
atFoot ∷ { metrics ∷ TextMetrics, found ∷ Found } → Aff Unit
atFoot { metrics, found } = do
  found.leg.to `shouldEqual` found.slant.to
  faultless metrics (fixedGap unit) found

-- | No fault of the contact (R8) or of the drawing.
faultless ∷ TextMetrics → Units → Found → Aff Unit
faultless metrics textGap found =
  ( contactFaults metrics textGap found
      <> boundsFaults metrics found.drawing
      <> clearanceFaults metrics textGap found.drawing
      <> connectorFaultsOf metrics found.drawing
  ) `shouldEqual` []

-- | D12 with the fixed metric and the ink that blocks every point between
-- | the slant's ends: one box under "w", from 3000 before the word, past
-- | the slant's top, to the furthest whole place along the word that the
-- | oracle lets a leg from the foot pass. A leg one step above the foot
-- | lies 65 nearer the box, so the oracle fails it, and every leg above.
blockedToFoot ∷ Unit → Either String { metrics ∷ TextMetrics, found ∷ Found }
blockedToFoot _ = do
  plain ← styleWith [] >>= foundWith
  right ← note "no ink lets the foot's leg pass"
    ( Array.find (clearsAt plain (toFoot plain) <<< inkTo)
        (furthestFirst (alongWord plain plain.slant.to))
    )
  found ← styleWith (inkTo right) >>= foundWith
  pure { metrics: descendingMetrics (inkTo right), found }
  where
  toFoot plain = stepsFrom plain.leg.to plain.slant.to
  inkTo = inkBox (-3000)

-- | How many steps either side of the middle the tied case's nearest
-- | clear points lie.
tieSteps ∷ Int
tieSteps = 25

-- | How far those points lie from the middle along the slant: 25 steps
-- | of 65 units.
tieReach ∷ Int
tieReach = tieSteps * stepLength

-- | D12 with the fixed metric and one box of ink under the slant's
-- | middle, as wide as the oracle lets it be with a leg passing 25 steps
-- | above the lattice's middle and one at its mirror below: the two
-- | nearest clear points are as near, and R8 takes the upper. The plain
-- | drawing comes too, for its middle.
tiedAround ∷ Unit → Either String { plain ∷ Found, found ∷ Found, ink ∷ Inks }
tiedAround _ = do
  plain ← styleWith [] >>= foundWith
  left ← note "no ink lets the upper leg pass"
    ( Array.find (upperClears plain)
        (nearestFirst (middle plain - tieReach))
    )
  right ← note "no ink lets the lower leg pass"
    ( Array.find (lowerClears plain)
        (furthestFirst (middle plain + tieReach + stepLength))
    )
  found ← styleWith (inkBox left right) >>= foundWith
  pure { plain, found, ink: inkBox left right }
  where
  middle plain = alongWord plain plain.leg.to
  upper plain = stepOf plain - tieSteps
  upperClears plain left =
    clearsAt plain (negate tieSteps) (inkBox left (middle plain))
  lowerClears plain right =
    clearsAt plain (mirrorOf plain (upper plain) - stepOf plain)
      (inkBox (middle plain) right)

-- | The step as far below the slant's true middle as the step given is
-- | above it. With an odd number of steps the true middle lies half a
-- | step below the lattice's, so the mirror of the step 25 above the
-- | lattice's middle is the step 26 below it.
mirrorOf ∷ Found → Int → Int
mirrorOf found step = stepsFrom found.slant.from found.slant.to - step

-- | A step's length along the slant, in units.
stepLength ∷ Int
stepLength = 65

-- | That the contact lies the tie's steps above the middle, that its
-- | mirror below clears too, and that the drawing has no fault.
upperOfTwo ∷ { plain ∷ Found, found ∷ Found, ink ∷ Inks } → Aff Unit
upperOfTwo { plain, found, ink } = do
  stepOf found `shouldEqual` (stepOf plain - tieSteps)
  inkFaults metrics (fixedGap unit) found
    (mirrorOf found (stepOf found) - stepOf found)
    `shouldEqual` []
  faultless metrics (fixedGap unit) found
  where
  metrics = descendingMetrics ink

-- | Whether the oracle passes the plain drawing's leg moved the steps
-- | given from the middle, with the ink given.
clearsAt ∷ Found → Int → Inks → Boolean
clearsAt found shift ink = Array.null
  (inkFaults (descendingMetrics ink) (fixedGap unit) found shift)

type Inks = Array (Tuple String Ink)

-- | One box of ink under "w", as deep as the fixed metric's descent,
-- | between the places given along the word.
inkBox ∷ Int → Int → Inks
inkBox left right = [ Tuple "w" { left, right, depth: 320 } ]

-- | The whole places along the word from the one given back 600, the
-- | furthest first.
furthestFirst ∷ Int → Array Int
furthestFirst place = map (place - _) (Array.range 0 600)

-- | The whole places along the word from the one given on 600, the
-- | nearest first.
nearestFirst ∷ Int → Array Int
nearestFirst place = map (place + _) (Array.range 0 600)

-- | How far along the word's baseline the point lies, rounded down: its
-- | dot product from the word's start with (33, 56), divided by 65.
alongWord ∷ Found → Point → Int
alongWord found point =
  fromMaybe 0 (BigInt.toInt (product / BigInt.fromInt 65))
  where
  product = BigInt.fromInt 33 * (x point - x found.word.start)
    + BigInt.fromInt 56 * (y point - y found.word.start)

-- | The text gap of the reference settings at 1600.
fixedGap ∷ Unit → Units
fixedGap _ = (settingsAt (fromInt 1600)).textGap

-- | The style of the fixed metric at 1600 with the inks given, at the
-- | reference settings.
styleWith ∷ Array (Tuple String Ink) → Either String Style
styleWith inks = lmap show
  ( mkStyle (descendingMetrics inks) (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )

-- | D12 drawn in the style, with its "whose".
foundWith ∷ Style → Either String Found
foundWith style = drawnAll style unhappyIsTheMan >>= foundIn "whose"

-- | "The boy gyp kite soared laughed.": the gallery's relative possessive
-- | with a word of descenders where "whose" stands (the format does not
-- | police the word).
boyGypKite ∷ Analysis
boyGypKite = analysisOf "The boy gyp kite soared laughed."
  ( clauseOf (single (Noun "boy") [ Article "The", clauseOn gypKite ])
      (partOf [ "laughed" ] [] Nothing Nothing)
  )
  where
  gypKite = clauseOf (single (Noun "kite") [ whoseOn "gyp" ])
    (partOf [ "soared" ] [] Nothing Nothing)
