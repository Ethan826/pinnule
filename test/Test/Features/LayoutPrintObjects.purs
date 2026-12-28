module Test.Features.LayoutPrintObjects (layoutPrintObjectsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Geometry (fromInt)
import Domain.Primitive (Drawing)
import Features.Layout.Style (settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.AppositiveAnalyses (lampOfLife)
import Test.CompoundAnalyses (cottonGrows)
import Test.CoordinatedAnalyses (mentalMoralMuscular)
import Test.Deferred (deferred)
import Test.ForkReading
  ( crossingUprights
  , dashedLevels
  , joinersOf
  )
import Test.CompoundAppositiveReading (openingApexAt)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn)
import Test.LayoutDiagrams (isLevel, isSlanted, segmentsOf)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (advanceIn, referenceMetrics)
import Test.OpeningForkReading (openingArms)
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
          , 3201
          , -5432
          , 9121
          , 3201
          , 5432
          , 16801
          , 3761
          , -5620
          , 3761
          , -188
          , 3761
          , 5244
          , 3201
          , -5432
          , 5432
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
  -- The dashed line stands 75 + 1680 = 1755 down (G4b). Its labels'
  -- base lies 1755 − 188 = 1567 down, so "and" keeps ceil((66 × 1567 +
  -- 130 × 100 + 65 × 75) / 112) = 1084 from the slant on its left and
  -- may end ceil((17875 − 66 × 447) / 112) = −103 from the one on its
  -- right: both gaps are 1084 + 2880 − 103 = 3861. The first slant
  -- stands 2085 right of the article's; the dash runs from 1034 past it
  -- to 1035 past the last, 2085 + 1034 = 3119 and 2085 + 7722 + 1035 =
  -- 10842 from the article's slant. G2d translates the group intact and
  -- centers its attachments and the two words.
  checkMain drawing = mainFacts drawing `shouldEqual`
    Just { centered: true, distances: map whole [ 3119, 10842, 1755 ] }
  relatives =
    { clauses: [ { verb: "referred", relative: "which" } ], port: AtLineEnd }

forkFacts ∷ Drawing → Maybe (Array BigInt)
forkFacts drawing = do
  label ← labelNamed "in" drawing
  line ← horizontalOf gap drawing label
  slant ← ownSlant gap drawing label
  upper ← Array.find (opensAbove line) (openingArms drawing)
  lower ← Array.find (opensBelow line) (openingArms drawing)
  upperTine ← Array.find (startsAt upper.to) (segmentsOf drawing)
  lowerTine ← Array.find (startsAt lower.to) (segmentsOf drawing)
  egypt ← labelNamed "Egypt" drawing
  india ← labelNamed "India" drawing
  states ← labelNamed "United States" drawing
  dash ← Array.find (joinsFork upper lower) (joinersOf drawing)
  -- The longer label "and" needs 2880 + 1521 + 138 = 4539 at the
  -- gentle angle. Two gaps already exceed 7.4 × 1120. The steep
  -- gap needs 2880 + 2406 + 138 = 5424, then rounds to 97 falls
  -- of 56, or 5432. The arms run 97 × 33 = 3201. Egypt and
  -- United States advance 4800 and 12480, plus two insets of 560.
  -- The text gap is 188.
  let across point = xOf point - xOf line.to
  let depth point = yOf point - yOf line.to
  pure
    [ yOf slant.to - yOf line.from
    , across upper.to
    , depth upper.to
    , across upperTine.to
    , across lower.to
    , depth lower.to
    , across lowerTine.to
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

  opensAbove line arm = line.to == arm.from && yOf arm.to < yOf arm.from
  opensBelow line arm = line.to == arm.from && yOf arm.to > yOf arm.from
  startsAt corner line = line.from == corner && isLevel line
  joinsFork upper lower segment = segment.from == upper.to
    && segment.to == lower.to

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
