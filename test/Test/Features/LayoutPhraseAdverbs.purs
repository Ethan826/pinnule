-- | A whole-phrase adverb's dependent and the centered object's clearance.
module Test.Features.LayoutPhraseAdverbs (layoutPhraseAdverbsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Geometry (Offset(..), Units, fromInt, toBigInt)
import Domain.Primitive
  ( Drawing
  , Label
  , Primitive(..)
  , Segment
  , Stroke
  , rightward
  )
import Domain.TextMetrics (noLength)
import Effect.Aff (Aff)
import Features.Layout.Slant (attachmentSpacing)
import Features.Layout.Style (Settings, settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.LayoutFixtures
  ( checkedStyle
  , drawnDiagram
  , fixtureSettings
  , withStrokes
  )
import Test.LayoutLegChecks (hangsByLeg, labelNamed, ownSlant)
import Test.LayoutDiagrams (labelsOf, segmentsOf)
import Test.Metrics (referenceMetrics)
import Test.Overlap (Polygon, strokeRectangle)
import Test.OverlapMargin (apartByFigure)
import Test.PhraseChecks
  ( angleAllowanceOf
  , horizontalOf
  , movedSegment
  , textPolygon
  , xOf
  , yOf
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutPhraseAdverbsSpec ∷ Spec Unit
layoutPhraseAdverbsSpec = describe "Features.Layout, a phrase's adverbs" do
  it "hangs almost on the slant of the phrase's single adverb"
    $ deferred \_ →
        case drawnReference nestedAdverb of
          Right drawing → checkNested drawing
          outcome → unexpected outcome
  it "draws every line of a phrase in its role, its object's branches too"
    $ deferred \_ →
        case drawnReference heavyPhrase, withStrokes identity of
          Right drawing, Right strokes → do
            map (strokeOf drawing) [ "in", "dark", "very" ]
              `shouldEqual` Array.replicate 3 (Just strokes.heavy)
          outcome, _ → unexpected outcome
  it "spaces a phrase's object's slants by the phrase's role" $ deferred \_ →
    case drawnDiagram fixtureSettings spacedPhrase, fixtureStyle unit of
      Right drawing, Right style → do
        slantsApart drawing "a" "b"
          `shouldEqual` Just (toBigInt (attachmentSpacing style Primary))
      outcome, _ → unexpected outcome
  it "keeps the first attachment 0.7 T past the figure and its branches clear"
    $ deferred \_ →
        case drawnReference darkUnderOnly of
          Right drawing → do
            figureGap drawing `shouldEqual` Just true
          outcome → unexpected outcome
  it "reports an unrelated stroke touching the rising side" $ deferred \_ →
    case drawnReference darkUnderOnly of
      Right drawing → checkContact drawing
      outcome → unexpected outcome
  where
  checkNested drawing = hangsByLeg (referenceGap unit) drawing "almost" "only"
    `shouldEqual` true
  checkContact drawing = map figureGap (withContact drawing)
    `shouldEqual` Just (Just false)
  fixtureStyle _ = checkedStyle fixtureSettings
  nestedAdverb = subjectWith
    [ phrase Secondary "in" (wordSlot "pond" [])
        [ Slant
            { role: Secondary, word: "only", dependents: [ plain "almost" ] }
        ]
    ]
  heavyPhrase = subjectWith
    [ phrase Primary "in" (wordSlot "x" [ dark ]) [] ]
  spacedPhrase = subjectWith
    [ phrase Primary "in" (wordSlot "x" [ plain "a", plain "b" ]) [] ]
  darkUnderOnly = subjectWith
    [ phrase Secondary "in" (wordSlot "x" [ dark ]) [ plain "only" ] ]
  dark = Slant { role: Secondary, word: "dark", dependents: [ plain "very" ] }

-- | The reference settings at 1600, made when a check asks for them, not
-- | while the module loads.
referenceSettings ∷ Unit → Settings
referenceSettings _ = settingsAt (fromInt 1600)

-- | The reference settings' text gap.
referenceGap ∷ Unit → Units
referenceGap _ = (referenceSettings unit).textGap

-- | The diagram drawn with the reference settings, or why it could not be.
drawnReference ∷ Diagram → Either String Drawing
drawnReference diagram = drawnDiagram (referenceSettings unit) diagram

-- | Fails, showing the primitives drawn, or why nothing was.
unexpected ∷ ∀ a. Show a ⇒ Either String a → Aff Unit
unexpected outcome = fail (show outcome)

plain ∷ String → Branch
plain word = Slant { role: Secondary, word, dependents: [] }

phrase ∷ Role → String → Slot → Array Branch → Branch
phrase role preposition object phraseDependents = Phrase
  { role
  , preposition
  , dependents: []
  , object: Plain object
  , phraseDependents
  }

wordSlot ∷ String → Array Branch → Slot
wordSlot word branches =
  { words: NonEmptyArray.singleton word
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

-- | "entertainment | was" with the branches under the subject.
subjectWith ∷ Array Branch → Diagram
subjectWith branches = ClauseDiagram
  { role: Primary
  , first: Plain (wordSlot "entertainment" branches)
  , rest:
      [ { divider: SubjectPredicate Primary, slot: Plain (wordSlot "was" []) }
      ]
  }

strokeOf ∷ Drawing → String → Maybe Stroke
strokeOf drawing text = do
  label ← labelNamed text drawing
  _.stroke <$> ownSlant (referenceGap unit) drawing label

-- | How far right of the first label's slant the second's starts, with
-- | the fixtures' text gap.
slantsApart ∷ Drawing → String → String → Maybe BigInt
slantsApart drawing first second = do
  firstSlant ← slantOf first
  secondSlant ← slantOf second
  pure (xOf secondSlant.from - xOf firstSlant.from)
  where
  slantOf text =
    labelNamed text drawing >>= ownSlant fixtureSettings.textGap drawing

-- | The rising side lands at least 784 units before dark's attachment.
-- | Its entire stroke clears the object modifiers by the em / 16 margin.
figureGap ∷ Drawing → Maybe Boolean
figureGap drawing = do
  preposition ← labelNamed "in" drawing
  prepSlant ← ownSlant (referenceGap unit) drawing preposition
  horizontal ← horizontalOf (referenceGap unit) drawing preposition
  only ← labelNamed "only" drawing >>= ownSlant (referenceGap unit) drawing
  upright ← Array.find (uprightTo only) (segmentsOf drawing)
  side ← Array.find (risingFrom only) (segmentsOf drawing)
  dark ← labelNamed "dark" drawing >>= ownSlant (referenceGap unit) drawing
  firstClear ← sideClear drawing upright [ prepSlant, side, only ]
  secondClear ← sideClear drawing side [ upright, horizontal, only ]
  pure
    ( xOf dark.from - xOf side.to >= BigInt.fromInt 784
        && yOf side.to == yOf horizontal.from
        && firstClear
        && secondClear
    )
  where
  uprightTo only side = side.to == only.from
    && xOf side.from == xOf side.to
  risingFrom only side = side.from == only.from && yOf side.to < yOf side.from

-- | A parallel stroke just one unit above the rising side is unrelated
-- | to its joins and overlaps its ink. The same check must report it.
withContact ∷ Drawing → Maybe Drawing
withContact drawing = do
  only ← labelNamed "only" drawing >>= ownSlant (referenceGap unit) drawing
  side ← Array.find (risingFrom only) (segmentsOf drawing)
  pure (drawing { primitives = drawing.primitives <> [ contact side ] })
  where
  risingFrom only side = side.from == only.from && yOf side.to < yOf side.from
  contact = SegmentPrimitive <<< movedSegment
    (Offset { x: fromInt 0, y: fromInt (-1) })

-- | Check each side against every other stroke and every word. The only
-- | excluded strokes are its three explicitly identified joins.
sideClear ∷ Drawing → Segment → Array Segment → Maybe Boolean
sideClear drawing side joins = do
  stroke ← strokeRectangle side
  unrelated ← traverse strokeRectangle others
  words ← traverse wordShape (labelsOf drawing)
  pure
    ( Array.all (apartByFigure margin stroke) unrelated
        && Array.all (clearWord stroke) words
    )
  where
  margin = BigInt.fromInt 100
  others = Array.filter (not <<< (_ `Array.elem` (Array.cons side joins)))
    (segmentsOf drawing)
  clearWord stroke word = apartByFigure (margin + word.allowance) stroke
    word.box

-- | The fixed metric has no glyph descenders. The receiving word "x"
-- | has only its body above the baseline; all other boxes are complete.
wordShape ∷ Label → Maybe { box ∷ Polygon, allowance ∷ BigInt }
wordShape label = { box: _, allowance } <$> textPolygon metrics label
  where
  metrics =
    if label.text == "x" then referenceMetrics { descent = noLength }
    else referenceMetrics
  allowance =
    if label.direction == rightward then zero
    else angleAllowanceOf referenceMetrics label
