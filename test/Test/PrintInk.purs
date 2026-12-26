-- | Layout checks against the committed EB Garamond outlines.
module Test.PrintInk (printInkSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Foldable (for_, maximum)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple(..), uncurry)
import Data.Variant (Variant)
import Domain.Diagram (Diagram(..), Part(..), Role(..), Sides(..))
import Domain.Font (fontMetrics)
import Domain.Primitive (directionX, directionY, strokeWidth)
import Domain.TextMetrics (TextMetrics, lengthUnits, mkLength)
import Data.Either (Either, either, note)
import Domain.Geometry (Offset(..), Point(..), displace, fromInt, toBigInt)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.ForkReading (joinersOf, labelNamed, xOf, yOf)
import Features.Layout.Style
  ( Style
  , StyleErrors
  , mkStyle
  , referenceFontSize
  , settingsAt
  )
import Test.GaramondLayout (drawnWith)
import Test.Fonts (ebGaramond)
import Test.LayoutDiagrams (clause, slotOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Position = { x ∷ BigInt, y ∷ BigInt }
type Ink = { separated ∷ Boolean, overlaps ∷ Boolean }

foreign import printInkImpl ∷ Position → Position → Effect Ink

type InkBox = { left ∷ BigInt, right ∷ BigInt, top ∷ BigInt, bottom ∷ BigInt }

foreign import openingInkImpl
  ∷ String → Position → { x ∷ Int, y ∷ Int } → InkBox → Effect Boolean

printInkSpec ∷ Spec Unit
printInkSpec = do
  slantedInkSpec
  openingInkSpec

slantedInkSpec ∷ Spec Unit
slantedInkSpec = it "clears Élan under gypsy and detects ink moved into it"
  $ deferred \_ → inProduction \_ style →
      either fail compareInk do
        drawing ← drawnWith style diagram
        upper ← note "no gypsy" (labelNamed "gypsy" drawing)
        lower ← note "no Élan" (labelNamed "Élan" drawing)
        pure { upper: upper.start, lower: lower.start }
  where
  diagram = clause (slotOf "gypsy" [ "Élan" ]) (slotOf "rests" []) []
  compareInk { upper, lower } = do
    clear ← liftEffect (printInkImpl (position upper) (position lower))
    clear `shouldEqual` { separated: true, overlaps: false }
    -- Moving up 150 whole steps preserves the slanted baseline's gap.
    let
      moved = displace lower (Offset { x: fromInt (-4950), y: fromInt (-8400) })
    crossed ← liftEffect (printInkImpl (position upper) (position moved))
    crossed `shouldEqual` { separated: false, overlaps: true }

position ∷ Point → Position
position (Point point) = { x: toBigInt point.x, y: toBigInt point.y }

inProduction ∷ (TextMetrics → Style → Aff Unit) → Aff Unit
inProduction use = do
  font ← ebGaramond
  either fail (uncurry use) do
    table ← font
    size ← note "invalid production font size" (mkLength referenceFontSize)
    let metrics = fontMetrics table size
    style ← lmap show (checked metrics)
    pure (Tuple metrics style)
  where
  checked metrics =
    mkStyle metrics (settingsAt referenceFontSize)
      ∷ Either (Variant (StyleErrors ())) Style

openingInkSpec ∷ Spec Unit
openingInkSpec = describe "EB Garamond on the opening side" do
  for_ [ "and", "or", "x", "p" ] openingInk

openingInk ∷ String → Spec Unit
openingInk word = it ("places the outline of " <> show word <> " feet first")
  $ deferred \_ → inProduction \metrics style →
      either fail (compareOpening word) (settingOf metrics style word)

type OpeningInk =
  { box ∷ InkBox
  , start ∷ Position
  , expectedStart ∷ Position
  , direction ∷ { x ∷ Int, y ∷ Int }
  , descent ∷ BigInt
  }

settingOf ∷ TextMetrics → Style → String → Either String OpeningInk
settingOf metrics style word = do
  drawing ← drawnWith style (openingDiagram word)
  dash ← note "no opening dash" (Array.head (joinersOf drawing))
  label ← note "no conjunction" (labelNamed word drawing)
  advance ← lmap show (toBigInt <<< lengthUnits <$> metrics.advance word)
  descenders ← lmap show (metrics.descenders word)
  let
    halfStroke = (toBigInt (strokeWidth dash.stroke) + one) / BigInt.fromInt 2
    hair = toBigInt referenceFontSize / BigInt.fromInt 16
    descent = fromMaybe zero (maximum (map (toBigInt <<< _.depth) descenders))
    right = xOf dash.from - halfStroke - hair
    baseline = right - descent
    top = yOf dash.from + (yOf dash.to - yOf dash.from - advance) / two
    bottom = top + advance
  pure
    { box: { left: baseline - tall, right, top, bottom }
    , start: position label.start
    , expectedStart: { x: baseline, y: bottom }
    , direction:
        { x: directionX label.direction, y: directionY label.direction }
    , descent
    }
  where
  tall = toBigInt (lengthUnits metrics.tallLetter)
  two = BigInt.fromInt 2

compareOpening ∷ String → OpeningInk → Aff Unit
compareOpening word ink = do
  ink.start `shouldEqual` ink.expectedStart
  ink.direction `shouldEqual` { x: 0, y: -1 }
  when (word == "p") ((ink.descent > zero) `shouldEqual` true)
  inside ← liftEffect (openingInkImpl word ink.start ink.direction ink.box)
  inside `shouldEqual` true
  reversed ← liftEffect (openingInkImpl word ink.start { x: 0, y: 1 } ink.box)
  reversed `shouldEqual` false

openingDiagram ∷ String → Diagram
openingDiagram word = ClauseDiagram
  { role: Primary, first: Forked fork, rest: [] }
  where
  fork =
    { role: Primary
    , joinerRole: Connector
    , sides: Opening
    , first: conjunct "cats"
    , rest: NonEmptyArray.singleton { joiner: word, conjunct: conjunct "birds" }
    , correlative: Nothing
    , shared: []
    }
  conjunct text = { first: slotOf text [], rest: [] }
