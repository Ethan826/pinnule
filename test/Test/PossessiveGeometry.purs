-- | "whose" drawn (P3-T02c ruling 4), D12 in EB Garamond and with the
-- | fixed metric: no bounds, clearance or connector fault, one connector,
-- | and each fact `Test.PossessiveDrawn` reads, the leg meeting the slant
-- | at its middle (R4); the leg's least length, an em and a half, binds
-- | for a short subject, and D12's centered subject makes clearance
-- | bind even with that minimum (G2d). The port can also reach past the
-- | least under a subject whose word descends from its start, which
-- | moves the slant right of the line's start (P2-T04d).
module Test.PossessiveGeometry (possessiveGeometrySpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Domain.Geometry (Units, fromInt, toBigInt)
import Domain.Primitive (Drawing)
import Effect.Aff (Aff)
import JS.BigInt (BigInt)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Style
  ( MarkLength(..)
  , Settings
  , Style
  , settingsAt
  , settingsOf
  , sixteenthOfEm
  )
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (checkedStyle, drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.PossessiveAdverbAnalyses (unhappyIsTheMan, whoseOn)
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..))
import Test.RelativeBuilders (analysisOf, clauseOf, clauseOn, partOf, single)
import Test.PossessiveDrawn (Rule, legOf, whoseFaults)
import Test.RelativeConnectors (connectorFaultsOf, connectorsOf)
import Test.RelativeDrawn (x)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

possessiveGeometrySpec ∷ Spec Unit
possessiveGeometrySpec = describe "Features.Layout, \"whose\" drawn" do
  it "draws D12 in EB Garamond: port, leg and foot, faultless" $ deferred \_ →
    withGaramond (garamondSettings unit) \metrics style →
      faultsOf (drawnAll style unhappyIsTheMan) (ruleOf metrics style)
        metrics
        (garamondSettings unit).textGap
  it "draws D12 with the fixed metric: port, leg and foot, faultless"
    $ deferred \_ → fixedFaults fixtureSettings
  it "lets the leg's least, an em and a half, bind a short subject's port"
    $ deferred \_ → do
        -- With a two-letter subject, shorter divider and finer bands,
        -- the centered slant needs less room on the left. The 2400
        -- least leg binds; the zero-minimum test below checks the ray.
        fixedFaultsFor shortPossessive shortSettings
        lengths ← legLengthsFor shortPossessive shortSettings
        lengths `shouldEqual` [ toBigInt fixtureSettings.possessiveLeg ]
  it "lets the clearance bind D12's centered subject's port"
    $ deferred \_ → do
        -- With no least leg the port stands where its ray just clears
        -- the clause: `whoseFaults` fails a port that could stand a unit
        -- further right unless the leg is at its least.
        fixedFaults noLeastLeg
        lengths ← legLengths noLeastLeg
        map (_ > toBigInt fixtureSettings.possessiveLeg) lengths
          `shouldEqual` [ true ]
        legLengths fixtureSettings >>= (_ `shouldEqual` lengths)
  it "lets clearance bind a short subject's port when its least is zero"
    $ deferred \_ → do
        fixedFaultsFor shortPossessive shortNoLeast
        lengths ← legLengthsFor shortPossessive shortNoLeast
        map (between zero (toBigInt fixtureSettings.possessiveLeg)) lengths
          `shouldEqual` [ true ]
  it "keeps the leg's least an em and a half, its own setting (R4)"
    $ deferred \_ → do
        (settingsAt (fromInt 1600)).possessiveLeg `shouldEqual` fromInt 2400
        (settingsAt (fromInt 1000)).possessiveLeg `shouldEqual` fromInt 1500
        fixtureSettings.slantExtension `shouldEqual` FixedLength (fromInt 400)
  it "lets the clearance bind past the least under \"pygmy\" in EB Garamond"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style → do
          -- The descenders of p, y and g push the "whose" slant right
          -- (P2-T04d), and the port's ray must clear the line's start,
          -- so the leg is longer than its least: `whoseFaults` fails a
          -- port that could stand a unit further right.
          faultsOf (drawnAll style zooWhosePygmy) (ruleOf metrics style)
            metrics
            (garamondSettings unit).textGap
          map (_ > toBigInt (settingsOf style).possessiveLeg)
            ( either (const []) (Array.concatMap legLengthsIn)
                (drawnAll style zooWhosePygmy)
            )
            `shouldEqual` [ true ]
  where
  noLeastLeg = fixtureSettings { possessiveLeg = mempty }
  shortNoLeast = shortSettings { possessiveLeg = mempty }
  between low high length = length > low && length < high

fixedFaults ∷ Settings → Aff Unit
fixedFaults = fixedFaultsFor unhappyIsTheMan

fixedFaultsFor ∷ Analysis → Settings → Aff Unit
fixedFaultsFor analysis settings = either fail checked (checkedStyle settings)
  where
  checked style = faultsOf (drawn settings analysis)
    (ruleOf referenceMetrics style)
    referenceMetrics
    settings.textGap

-- | The length of each leg D12's drawings draw with the fixed metric.
legLengths ∷ Settings → Aff (Array BigInt)
legLengths = legLengthsFor unhappyIsTheMan

legLengthsFor ∷ Analysis → Settings → Aff (Array BigInt)
legLengthsFor analysis settings = either failed pure do
  drawings ← drawn settings analysis
  pure (Array.concatMap legLengthsIn drawings)
  where
  failed reason = fail reason $> []

shortPossessive ∷ Analysis
shortPossessive = analysisOf "The man whose ox escaped ran."
  ( clauseOf (single (Noun "man") [ Article "The", clauseOn whoseOx ])
      (partOf [ "ran" ] [] Nothing Nothing)
  )
  where
  whoseOx = clauseOf (single (Noun "ox") [ whoseOn "whose" ])
    (partOf [ "escaped" ] [] Nothing Nothing)

shortSettings ∷ Settings
shortSettings = fixtureSettings
  { subjectDividerDrop = FixedLength (fromInt 150), bandHeight = fromInt 200 }

-- | The length of each leg the drawing draws.
legLengthsIn ∷ Drawing → Array BigInt
legLengthsIn drawing = Array.mapMaybe lengthOf (connectorsOf drawing)
  where
  lengthOf connector = map lengthAlong (legOf drawing connector)
  lengthAlong leg = x leg.to - x leg.from

-- | "The zoo whose pygmy escaped closed.": a relative possessive on a
-- | subject whose word descends from its start.
zooWhosePygmy ∷ Analysis
zooWhosePygmy = analysisOf "The zoo whose pygmy escaped closed."
  ( clauseOf (single (Noun "zoo") [ Article "The", clauseOn whosePygmy ])
      (partOf [ "closed" ] [] Nothing Nothing)
  )
  where
  whosePygmy = clauseOf (single (Noun "pygmy") [ whoseOn "whose" ])
    (partOf [ "escaped" ] [] Nothing Nothing)

ruleOf ∷ TextMetrics → Style → Rule
ruleOf metrics style =
  { metrics
  , clearing:
      { width: connectorWidth style, margin: sixteenthOfEm (settingsOf style) }
  , leastLeg: (settingsOf style).possessiveLeg
  , textGap: (settingsOf style).textGap
  }

-- | No fault of any drawing, or why there is none to check.
faultsOf
  ∷ Either String (Array Drawing) → Rule → TextMetrics → Units → Aff Unit
faultsOf drawings rule metrics textGap =
  either fail checked drawings
  where
  checked found = do
    Array.length found `shouldEqual` 1
    Array.concatMap faults found `shouldEqual` []
  faults drawing = whoseFaults rule drawing
    <> boundsFaults metrics drawing
    <> clearanceFaults metrics textGap drawing
    <> connectorFaultsOf metrics drawing
