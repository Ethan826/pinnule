-- | G4a's whole-phrase figure, measured from the centerlines.
module Test.Features.LayoutPhraseOffset (layoutPhraseOffsetSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), fromMaybe, isJust)
import Data.Variant (Variant)
import Domain.Diagram
  ( Apposition(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Diagram as Diagram
import Domain.Geometry (fromInt, toBigInt)
import Domain.Primitive (Drawing, Pattern(..), strokePattern, strokeWidth)
import Domain.TextMetrics (TextMetrics, lengthUnits, mkLength)
import Effect.Aff (Aff)
import Features.Layout.Style (Settings, Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.Features.LayoutPhraseOffsetSettings (heavyLight, lowHang)
import Test.Features.LayoutPhraseOffsetSettings as OffsetSettings
import Test.LayoutDiagrams (segmentsOf)
import Test.LayoutFixtures (laidOut)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (fixedMetrics, oneLongWord)
import Test.PhraseChecks (horizontalOf, xOf, yOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutPhraseOffsetSpec ∷ Spec Unit
layoutPhraseOffsetSpec = describe "Features.Layout, a whole-phrase figure" do
  it "rounds the offset and depth independently at 1600" $ deferred \_ →
    figureAt (fixedMetrics 1600) (settingsAt (fromInt 1600)) "in" "x"
      330
      2079
  it "rounds the offset and depth independently at 16000" $ deferred \_ →
    -- .3 × 11200 / 33 rounds to 102; 1.85 × 11200 / 21 to 987.
    figureAt (fixedMetrics 16000) (settingsAt (fromInt 16000)) "in" "x"
      3366
      20727
  it "takes the geometry from the tall letter" $ deferred \_ →
    -- .3 × 1200 / 33 rounds to 11; 1.85 × 1200 / 21 to 106.
    figureAt (taller 1200) (settingsAt (fromInt 1600)) "in" "x" 363 2226
  it "rounds ties to the larger lattice point" $ deferred \_ → do
    -- 1155 / 110 = 10.5; 1.85 × 1155 / 21 = 101.75.
    figureAt (taller 1155) (settingsAt (fromInt 1600)) "in" "x" 363 2142
    -- 1.85 × 1050 / 21 = 92.5, and .3 × 1050 / 33 rounds to 10.
    figureAt (taller 1050) (settingsAt (fromInt 1600)) "in" "x" 330 1953
  it "still draws with a low hang gap" $ deferred \_ →
    figureAt (fixedMetrics 1600) (lowHang unit) "in" "atmosphere" 330 2079
  it "hangs the figure past a long preposition's whole word" $ deferred \_ →
    figureAt (oneLongWord 1 "alongside" 10000) (heavyLight unit)
      "alongside"
      "x"
      330
      2079
  it "extends a fork's receiving stem without changing its conjuncts"
    $ deferred \_ → exceptionalObject (Forked shortFork)
  it "keeps a compound appositive with its object as a whole"
    $ deferred \_ → exceptionalObject (Plain apposed)
  it "occupies both complete stroke polygons" $ deferred \_ →
    OffsetSettings.wholeFigurePolygons unit `shouldEqual` Right true
  where
  metrics = fixedMetrics 1600
  taller height = metrics
    { tallLetter = fromMaybe metrics.tallLetter (mkLength (fromInt height)) }
  apposed = (wordSlot "pair" [])
    { appositive = Just (CompoundApposition shortFork) }

shortFork ∷ Diagram.Fork
shortFork =
  { role: Secondary
  , joinerRole: Connector
  , sides: Opening
  , first: conjunct "a"
  , rest: NonEmptyArray.singleton { joiner: "and", conjunct: conjunct "b" }
  , correlative: Nothing
  , shared: []
  }
  where
  conjunct word = { first: wordSlot word [], rest: [] }

exceptionalObject ∷ Part → Aff Unit
exceptionalObject object = either fail check paired
  where
  metrics = fixedMetrics 1600
  settings = settingsAt (fromInt 1600)
  draw modified = drawnWithMetrics metrics settings
    (withPart "in" object modified)
  paired = { before: _, after: _ } <$> draw false <*> draw true
  check pair = do
    map _.within (figureOf metrics settings "in" pair.after) `shouldEqual` Just
      true
    clearanceFaults metrics settings.textGap pair.after `shouldEqual` []
    isJust (forkDifference pair.before) `shouldEqual` true
    forkDifference pair.before `shouldEqual` forkDifference pair.after
  forkDifference drawing = do
    preposition ← labelNamed "in" drawing
    stem ← horizontalOf settings.textGap drawing preposition
    a ← labelNamed "a" drawing
    b ← labelNamed "b" drawing
    let
      relative label =
        { x: xOf label.start - xOf stem.to
        , y: yOf label.start - yOf stem.to
        }
    pure
      { first: relative a
      , second: relative b
      , noun: map relative (labelNamed "pair" drawing)
      }

figureAt ∷ TextMetrics → Settings → String → String → Int → Int → Aff Unit
figureAt metrics settings preposition object left depth =
  either fail check (drawnWithMetrics metrics settings diagram)
  where
  diagram = withPhrase preposition object
  check drawing = do
    figureOf metrics settings preposition drawing `shouldEqual`
      Just
        { left: BigInt.fromInt left
        , depth: BigInt.fromInt depth
        , upright: true
        , rising: true
        , light: true
        , within: true
        }
    clearanceFaults metrics settings.textGap drawing `shouldEqual` []

type Figure =
  { left ∷ BigInt
  , depth ∷ BigInt
  , upright ∷ Boolean
  , rising ∷ Boolean
  , light ∷ Boolean
  , within ∷ Boolean
  }

figureOf ∷ TextMetrics → Settings → String → Drawing → Maybe Figure
figureOf metrics settings preposition drawing = do
  prep ← labelNamed preposition drawing
  principal ← ownSlant gap drawing prep
  horizontal ← horizontalOf gap drawing prep
  only ← labelNamed "only" drawing >>= ownSlant gap drawing
  first ← Array.find (endsAt only.from) segments
  second ← Array.find (startsUp only.from) segments
  let
    left = xOf horizontal.from - xOf only.from
    depth = yOf only.from - yOf horizontal.from
    run = xOf second.to - xOf second.from
    fall = yOf second.from - yOf second.to
    onSlant = (xOf first.from - xOf principal.from) * BigInt.fromInt 56
      == (yOf first.from - yOf principal.from) * BigInt.fromInt 33
    light segment = strokePattern segment.stroke == Solid
      && toBigInt (strokeWidth segment.stroke)
        == toBigInt settings.lines.secondary.width
  pure
    { left
    , depth
    , upright: xOf first.from == xOf first.to && onSlant
        && yOf first.from < yOf horizontal.from
    , rising: run * BigInt.fromInt 21 == fall * BigInt.fromInt 20
        && yOf second.to == yOf horizontal.from
    , light: Array.all light [ first, second, only ]
    , within: xOf second.to > xOf horizontal.from
        && (xOf horizontal.to - xOf second.to) * BigInt.fromInt 10
          >= BigInt.fromInt 7 * toBigInt (lengthUnits metrics.tallLetter)
    }
  where
  segments = segmentsOf drawing
  gap = settings.textGap
  endsAt point segment = segment.to == point
  startsUp point segment = segment.from == point
    && yOf segment.to < yOf point

drawnWithMetrics ∷ TextMetrics → Settings → Diagram → Either String Drawing
drawnWithMetrics metrics settings diagram = styled >>= draw
  where
  styled = lmap show (mkStyle metrics settings ∷ Either Refusal Style)
  draw style = laidOut style diagram

type Refusal = Variant (StyleErrors ())

withPhrase ∷ String → String → Diagram
withPhrase preposition object = withPart preposition
  (Plain (wordSlot object []))
  true

withPart ∷ String → Part → Boolean → Diagram
withPart preposition object modified = ClauseDiagram
  { role: Primary
  , first: Plain (wordSlot "entertainment" [ phrase ])
  , rest: [ { divider: SubjectPredicate Primary, slot: was } ]
  }
  where
  was = Plain (wordSlot "was" [])
  phrase = Phrase
    { role: Secondary
    , preposition
    , dependents: []
    , object
    , phraseDependents: if modified then adverbs else []
    }
  adverbs = [ Slant { role: Secondary, word: "only", dependents: [] } ]

wordSlot ∷ String → Array Branch → Diagram.Slot
wordSlot word branches =
  { words: NonEmptyArray.singleton word
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
