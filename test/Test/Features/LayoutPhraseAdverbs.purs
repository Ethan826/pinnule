-- | The adverbs of a whole phrase, the roles of a phrase's object, and the
-- | object's shift (P2-T03 ruling 3, owner rulings R1 and R2), with the
-- | fixed metric and the reference settings at 1600: an em / 16 of 100, a
-- | light stroke of 75, a heavy one of 150.
-- |
-- | - A second adverb of the whole phrase hangs from a level leg off the
-- |   preposition's slant, below the junction (R2 b, R3).
-- | - Every line of the phrase, its object's branches and their legs
-- |   included, takes the role of the preposition's slant (ruling 3).
-- | - When the object's branches would reach what hangs from the slant,
-- |   the object moves right by the least amount that leaves an em / 16
-- |   between their extents in every band they share (R2 c, G2c R18).
-- |   The nearest band's gap is exactly 100, so one unit less fails.
module Test.Features.LayoutPhraseAdverbs (layoutPhraseAdverbsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (foldl, minimum)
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
import Domain.Extent (Extent, extentOf, merge, noExtent)
import Domain.Geometry (Units, fromInt, toBigInt)
import Domain.Primitive (Drawing, Segment, Stroke)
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
import Test.LayoutLegChecks (hangsByLeg, labelNamed, levelLegs, ownSlant)
import Test.Metrics (referenceMetrics)
import Test.Overlap (Polygon, miterJoin, strokeRectangle)
import Test.PhraseChecks
  ( connectorsOf
  , cornersOf
  , gapsBetween
  , horizontalOf
  , objectOn
  , textPolygon
  , xOf
  , yOf
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutPhraseAdverbsSpec ∷ Spec Unit
layoutPhraseAdverbsSpec = describe "Features.Layout, a phrase's adverbs" do
  it "hangs a second adverb of the phrase by a leg, below the junction"
    $ deferred \_ →
        case drawnReference twoAdverbs of
          Right drawing → do
            hangsByLeg (referenceGap unit) drawing "also" "in"
              `shouldEqual` true
            belowJunction drawing "also" `shouldEqual` Just true
            Array.length (connectorsOf drawing) `shouldEqual` 1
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
  it "moves the object right by the least fit, an em / 16 from only"
    $ deferred \_ →
        case drawnReference darkUnderOnly of
          Right drawing → do
            map (_ > BigInt.fromInt 400) (objectInset drawing)
              `shouldEqual` Just true
            nearestBandGap drawing `shouldEqual` Just (BigInt.fromInt 100)
          outcome → unexpected outcome
  where
  fixtureStyle _ = checkedStyle fixtureSettings
  twoAdverbs = subjectWith
    [ phrase Secondary "in" (wordSlot "x" []) [ plain "only", plain "also" ] ]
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

-- | Whether the leg of the adverb's slant lies below the junction of "in".
belowJunction ∷ Drawing → String → Maybe Boolean
belowJunction drawing adverb = do
  preposition ← labelNamed "in" drawing
  horizontal ← horizontalOf (referenceGap unit) drawing preposition
  label ← labelNamed adverb drawing
  slant ← ownSlant (referenceGap unit) drawing label
  leg ← Array.find (endsAt slant) (levelLegs drawing)
  pure (yOf leg.from > yOf horizontal.from)
  where
  endsAt slant leg = leg.to == slant.from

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

-- | How far right of the junction the object's words start.
objectInset ∷ Drawing → Maybe BigInt
objectInset drawing = do
  preposition ← labelNamed "in" drawing
  horizontal ← horizontalOf (referenceGap unit) drawing preposition
  object ← objectOn (referenceGap unit) drawing horizontal
  pure (xOf object.start - xOf horizontal.from)

-- | The least gap, over the bands both occupy, between the extent of what
-- | hangs from "in"'s slant (its stroke, the corner at its junction, the
-- | connector if there is one, "only") and that of the object's branch
-- | ("dark", its leg and "very").
nearestBandGap ∷ Drawing → Maybe BigInt
nearestBandGap drawing = do
  hung ← extentOfShapes <$> hungShapes drawing
  branches ← extentOfShapes <$> branchShapes drawing
  minimum (gapsBetween hung branches)

hungShapes ∷ Drawing → Maybe (Array Polygon)
hungShapes drawing = do
  preposition ← labelNamed "in" drawing
  slant ← ownSlant (referenceGap unit) drawing preposition
  only ← slantedShapes drawing "only"
  withSegments ([ slant ] <> connectorsOf drawing)
    (only <> Array.mapMaybe miterJoin (cornersOf drawing))

branchShapes ∷ Drawing → Maybe (Array Polygon)
branchShapes drawing = do
  dark ← slantedShapes drawing "dark"
  very ← slantedShapes drawing "very"
  label ← labelNamed "very" drawing
  verySlant ← ownSlant (referenceGap unit) drawing label
  leg ← Array.find (endsAt verySlant) (levelLegs drawing)
  withSegments [ leg ] (dark <> very)
  where
  endsAt slant leg = leg.to == slant.from

-- | A slanted label's box and its slant's stroke.
slantedShapes ∷ Drawing → String → Maybe (Array Polygon)
slantedShapes drawing text = do
  label ← labelNamed text drawing
  slant ← ownSlant (referenceGap unit) drawing label
  stroke ← strokeRectangle slant
  box ← textPolygon referenceMetrics label
  pure [ stroke, box ]

-- | The shapes with the strokes of the segments before them.
withSegments ∷ Array Segment → Array Polygon → Maybe (Array Polygon)
withSegments segments shapes = withShapes <$> traverse strokeRectangle segments
  where
  withShapes strokes = strokes <> shapes

extentOfShapes ∷ Array Polygon → Extent
extentOfShapes shapes = foldl merge noExtent (map measured shapes)
  where
  measured = extentOf (referenceSettings unit).bandHeight
