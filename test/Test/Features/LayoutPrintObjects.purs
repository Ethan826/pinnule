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
import Test.CompoundAppositiveReading (openingApexAt)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn)
import Test.LayoutDiagrams (isSlanted, segmentsOf)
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
  it "centers C23's wicks between its divider and the appositive apex"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          case drawnAll style lampOfLife of
            Right [ drawing ] → do
              let
                centered = do
                  divider ← Array.find objectDivider (segmentsOf drawing)
                  apex ← openingApexAt zero drawing
                  word ← labelNamed "wicks" drawing
                  advance ← advanceIn metrics word.text
                  let
                    excess = twice (xOf word.start) + advance
                      - xOf divider.from
                      - apex
                  pure (excess >= negate one && excess <= one)
              centered `shouldEqual` Just true
            outcome → fail (show outcome)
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
  it "centers C12's main line and keeps its joined modifiers' distances"
    $ deferred \_ →
        case drawn (settingsAt (fromInt 1600)) mentalMoralMuscular of
          Right [ drawing ] → checkMain drawing
          outcome → fail (show outcome)
  where
  phraseLine drawing name = labelNamed name drawing
    >>= horizontalOf (garamondSettings unit).textGap drawing
  twice = (*) (whole 2)
  objectDivider segment = yOf segment.from == zero
    && yOf segment.to < zero
    && xOf segment.from == xOf segment.to
  checkFork drawing = forkFacts drawing `shouldEqual`
    Just
      ( map whole
          [ 728
          , 3087
          , -4116
          , 10952
          , 3087
          , 4116
          , 18632
          , 5592
          , -4304
          , 5592
          , 772
          , 5592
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
  -- The previous article-to-dash distances are 3906 − 400 = 3506
  -- and 14113 − 400 = 13713, at depth 2413. G2d translates the
  -- group intact and centers its attachments and the two words.
  checkMain drawing = mainFacts drawing `shouldEqual`
    Just { centered: true, distances: map whole [ 3506, 13713, 2413 ] }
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
  -- G2d's padding is 560 in place of 400. Each conjunct's line grows
  -- by 2 × 160 and the word moves 160 from its old position, leaving
  -- the arms, joiner and phrase's slant geometry as at b8adf21.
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

mainFacts ∷ Drawing → Maybe { centered ∷ Boolean, distances ∷ Array BigInt }
mainFacts drawing = do
  baseline ← Array.find isBaseline (segmentsOf drawing)
  subject ← labelNamed "powers" drawing
  verb ← labelNamed "are improved" drawing
  divider ← Array.head (crossingUprights drawing)
  modifier ← labelNamed "The" drawing >>= ownSlant gap drawing
  dash ← Array.head (dashedLevels drawing)
  last ← Array.last (Array.filter (hangsBefore divider) (segmentsOf drawing))
  subjectAdvance ← advanceIn referenceMetrics subject.text
  verbAdvance ← advanceIn referenceMetrics verb.text
  let along point = xOf point - xOf baseline.from
  let boundary = along divider.from
  pure
    { centered: within (twice (along subject.start) + subjectAdvance - boundary)
        && within
          ( twice (along verb.start) + verbAdvance - boundary - along
              baseline.to
          )
        && within (along modifier.from + along last.from - boundary)
    , distances:
        [ xOf dash.from - xOf modifier.from
        , xOf dash.to - xOf modifier.from
        , yOf dash.from - yOf baseline.from
        ]
    }
  where
  gap = (settingsAt (fromInt 1600)).textGap
  isBaseline line = yOf line.from == zero && yOf line.to == zero
  hangsBefore divider segment = isSlanted segment && yOf segment.from == zero
    && xOf segment.from < xOf divider.from
  twice = (*) (whole 2)
  within difference = difference >= negate one && difference <= one

whole ∷ Int → BigInt
whole = BigInt.fromInt
