module Test.Features.LayoutPrintObjects (layoutPrintObjectsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Geometry (fromInt)
import Domain.Primitive (Corner, Drawing, Segment)
import Features.Layout.Style (settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.AppositiveAnalyses (lampOfLife)
import Test.CompoundAnalyses (cottonGrows)
import Test.CoordinatedAnalyses (mentalMoralMuscular)
import Test.Deferred (deferred)
import Test.ForkReading
  ( cornersOf
  , crossingUprights
  , dashedLevels
  , upperOpeningCorners
  )
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn)
import Test.LayoutDiagrams (segmentsOf)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (advanceIn, referenceMetrics)
import Test.PhraseChecks (horizontalOf, xOf, yOf)
import Test.RelativeAnalyses (placeToWhichYouReferred)
import Test.RelativePorts (portFactsOf)
import Test.RelativeRuns (PortAt(..))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutPrintObjectsSpec ∷ Spec Unit
layoutPrintObjectsSpec = describe "Features.Layout, printed phrase objects" do
  it "keeps C23's life centered between its junction and its line end"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          case drawnAll style lampOfLife of
            Right [ drawing ] → do
              let
                centered = do
                  line ← phraseLine drawing "of"
                  word ← labelNamed "life" drawing
                  advance ← advanceIn metrics word.text
                  let
                    excess = twice (xOf word.start) + advance
                      - xOf line.from
                      - xOf line.to
                  pure (excess >= negate (whole 2) && excess <= whole 2)
              centered `shouldEqual` Just true
            outcome → fail (show outcome)
  it "extends the slant under S02's fork while keeping the fork's upper arm"
    $ deferred \_ →
        case drawn (settingsAt (fromInt 1600)) cottonGrows of
          Right [ drawing ] → checkFork drawing
          outcome → fail (show outcome)
  it "lands the D11 connector at the end of the phrase object's line"
    $ deferred \_ →
        case drawn (narrow unit) placeToWhichYouReferred of
          Right [ drawing ] → checkPort drawing
          outcome → fail (show outcome)
  it "keeps C12's main line and joined modifiers at their base positions"
    $ deferred \_ →
        case drawn (settingsAt (fromInt 1600)) mentalMoralMuscular of
          Right [ drawing ] → checkMain drawing
          outcome → fail (show outcome)
  where
  phraseLine drawing name = labelNamed name drawing
    >>= horizontalOf (garamondSettings unit).textGap drawing
  twice = (*) (whole 2)
  checkFork drawing = forkFacts drawing `shouldEqual`
    Just
      ( map whole
          [ 728
          , 3087
          , -4116
          , 10632
          , 3087
          , 4116
          , 18312
          , 5432
          , -4304
          , 5432
          , 772
          , 5432
          , 3928
          , 4894
          , -4116
          , 4116
          ]
      )
  narrow _ = (settingsAt (fromInt 1600)) { wordPadding = fromInt 1 }
  checkPort drawing = do
    portFactsOf referenceMetrics relatives drawing `shouldEqual` []
    let
      grown = do
        preposition ← labelNamed "to" drawing
        line ← horizontalOf (narrow unit).textGap drawing preposition
        word ← labelNamed "which" drawing
        advance ← advanceIn referenceMetrics word.text
        let inset = xOf word.start - xOf line.from
        let difference = xOf line.to - xOf line.from - advance - twice inset
        pure (inset > one && difference >= whole (-2) && difference <= whole 2)
    grown `shouldEqual` Just true
  -- The coordinates relative to C12's baseline start at b8adf21.
  checkMain drawing = mainFacts drawing `shouldEqual`
    Just (map whole [ 400, 15585, 14317, 400, 3906, 14113, 2413 ])
  relatives =
    { clauses: [ { verb: "referred", relative: "which" } ], port: AtLineEnd }

forkFacts ∷ Drawing → Maybe (Array BigInt)
forkFacts drawing = do
  label ← labelNamed "in" drawing
  line ← horizontalOf gap drawing label
  slant ← ownSlant gap drawing label
  upper ← Array.find (opensAt line) (upperOpeningCorners drawing)
  lower ← Array.find (opensBelow line) (cornersOf drawing)
  egypt ← labelNamed "Egypt" drawing
  india ← labelNamed "India" drawing
  states ← labelNamed "United States" drawing
  dash ← Array.find (joinsFork upper lower) (segmentsOf drawing)
  -- The upper arm of S02 on the base grid takes 1029 steps of (3,-4).
  -- All remaining coordinates relative to the apex are from b8adf21.
  let across point = xOf point - xOf line.to
  let depth point = yOf point - yOf line.to
  pure
    [ yOf slant.to - yOf line.from
    , across upper.corner
    , depth upper.corner
    , across upper.to
    , across lower.corner
    , depth lower.corner
    , across lower.to
    , across egypt.start
    , depth egypt.start
    , across india.start
    , depth india.start
    , across states.start
    , depth states.start
    , across dash.from
    , depth dash.from
    , depth dash.to
    ]
  where
  gap = (settingsAt (fromInt 1600)).textGap

  opensAt ∷ Segment → Corner → Boolean
  opensAt line upper = line.to == upper.from
  opensBelow line lower = opensAt line lower
    && yOf lower.corner > yOf lower.from
  joinsFork upper lower segment = yOf segment.from == yOf upper.to
    && yOf segment.to == yOf lower.to
    && xOf segment.from == xOf segment.to

mainFacts ∷ Drawing → Maybe (Array BigInt)
mainFacts drawing = do
  baseline ← Array.find isBaseline (segmentsOf drawing)
  subject ← labelNamed "powers" drawing
  verb ← labelNamed "are improved" drawing
  divider ← Array.head (crossingUprights drawing)
  modifier ← labelNamed "The" drawing >>= ownSlant gap drawing
  dash ← Array.head (dashedLevels drawing)
  let along point = xOf point - xOf baseline.from
  pure
    [ along subject.start
    , along verb.start
    , along divider.from
    , along modifier.from
    , along dash.from
    , along dash.to
    , yOf dash.from - yOf baseline.from
    ]
  where
  gap = (settingsAt (fromInt 1600)).textGap
  isBaseline line = yOf line.from == zero && yOf line.to == zero

whole ∷ Int → BigInt
whole = BigInt.fromInt
