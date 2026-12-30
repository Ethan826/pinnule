-- | How a phrase packs beside its siblings (P2-T03 ruling 5), with the
-- | fixed metric and the reference settings: a phrase reaches below and
-- | to the side, so a slot holding one places each branch at the larger
-- | of `attachmentSpacing` after the one before and Kennedy's fit of its
-- | whole extent, an em / 16 apart; the phrase's extent holds its own
-- | horizontal, and its object, lowered to the junction, is measured in
-- | the bands it occupies there.
module Test.Features.LayoutPhrasePacking (layoutPhrasePackingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (foldl, minimum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Extent (Extent, extentOf, fit, merge, noExtent)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Units, fromBigInt, fromInt, negateUnits, toBigInt)
import Domain.Primitive
  ( Corner
  , Drawing
  , Label
  , Primitive(..)
  , Segment
  , rightward
  )
import Features.Layout.Branch (branchFragment)
import Features.Layout.Slant (attachmentSpacing)
import Features.Layout.Style (Settings, Style, settingsAt, sixteenthOfEm)
import Features.Layout.TextBox (levelTextPolygon, slantedTextPolygon)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.DrawingShapes (joinsOf, segmentsOf)
import Test.LayoutFixtures (checkedStyle, drawnDiagram, fixtureSettings)
import Test.LayoutLegChecks (attachmentsOf, labelNamed, ownSlant)
import Test.CurveShapes (curveEnvelope)
import Test.Metrics (advanceIn, referenceMetrics)
import Test.Overlap (Polygon, miterJoin, strokeRectangle)
import Test.PhraseChecks (gapsBetween, horizontalOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutPhrasePackingSpec ∷ Spec Unit
layoutPhrasePackingSpec = describe "Features.Layout, packing phrases" do
  it "fits a phrase after a plain slant, clear of it" $ deferred \_ →
    packed [ plain "A", phrase "in" "x" [] ] `shouldEqual` Right fittedClear
  it "fits a plain slant after a phrase, clear of it" $ deferred \_ →
    packed [ phrase "in" "x" [], plain "now" ] `shouldEqual` Right fittedClear
  it "keeps the next phrase's slant an em / 16 clear of the horizontal"
    $ deferred \_ →
        map horizontalGap (drawnDiagram widePadding twoPhrases)
          `shouldEqual` Right (Just (BigInt.fromInt 100))
  it "measures a phrase's extent where it is drawn, horizontal and all"
    $ deferred \_ →
        map extentsAgree (phraseFragment onlyIn) `shouldEqual` Right true
  where
  fittedClear = { faults: [], fitted: true, widened: true }
  -- G4d passes "in atmosphere" under "on y" where that shortens the
  -- line; under so long a subject it cannot, and the two stand side by side.
  twoPhrases = (subjectWith [ phrase "in" "atmosphere" [], phrase "on" "y" [] ])
    # withSubjectWord "entertainmententertainmententertainment"
  onlyIn = phrase "in" "atmosphere" [ plain "only" ]

-- | The reference settings at 1600, made when a check asks for them, not
-- | while the module loads.
referenceSettings ∷ Unit → Settings
referenceSettings _ = settingsAt (fromInt 1600)

plain ∷ String → Branch
plain word = Slant { role: Secondary, word, dependents: [] }

-- | A phrase on a one-word object, with the slants of the words that
-- | modify the whole phrase.
phrase ∷ String → String → Array Branch → Branch
phrase preposition object phraseDependents = Phrase
  { role: Secondary
  , preposition
  , dependents: []
  , object: Plain (wordSlot object)
  , phraseDependents
  }

wordSlot ∷ String → Slot
wordSlot word =
  { words: NonEmptyArray.singleton word
  , branches: []
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

-- | "entertainment | was" with the branches under the subject.
subjectWith ∷ Array Branch → Diagram
subjectWith branches = ClauseDiagram
  { role: Primary
  , first: Plain
      { words: NonEmptyArray.singleton "entertainment"
      , branches
      , appositive: Nothing
      , clauses: []
      , port: NoPort
      }
  , rest:
      [ { divider: SubjectPredicate Primary, slot: Plain (wordSlot "was") } ]
  }

-- | The clause with its subject's word replaced by the one given.
withSubjectWord ∷ String → Diagram → Diagram
withSubjectWord word (ClauseDiagram baseline) = ClauseDiagram
  baseline { first = renamed baseline.first }
  where
  renamed part = case part of
    Plain slot → Plain (wordsOf slot)
    other → other
  wordsOf slot = slot { words = NonEmptyArray.singleton word }

-- | The clearance faults; whether the second branch attaches exactly
-- | where ruling 5 puts it; and whether that is further than
-- | `attachmentSpacing`.
type Packing = { faults ∷ Array String, fitted ∷ Boolean, widened ∷ Boolean }

packed ∷ Array Branch → Either String Packing
packed branches = do
  style ← checkedStyle settings
  drawing ← drawnDiagram settings (subjectWith branches)
  required ← requiredGap style branches
  pure (packingOf style required drawing)
  where
  settings = referenceSettings unit

packingOf ∷ Style → Units → Drawing → Packing
packingOf style required drawing =
  { faults: clearanceFaults referenceMetrics textGap drawing
  , fitted: gap == toBigInt required
  , widened: toBigInt required > toBigInt (attachmentSpacing style Secondary)
  }
  where
  textGap = (referenceSettings unit).textGap
  gap = case attachmentsOf drawing of
    [ first, second ] → second - first
    _ → zero

-- | Ruling 5 for two branches: the first at the padding, the second at
-- | the larger of the spacing after it and the fit of its whole extent
-- | after the first's, an em / 16 apart; the distance between the two.
requiredGap ∷ Style → Array Branch → Either String Units
requiredGap style branches = case branches of
  [ first, second ] → do
    before ← lmap show (branchFragment style first)
    after ← lmap show (branchFragment style second)
    pure (gapBetween (shift padding before).extent after.extent)
  _ → Left "two branches expected"
  where
  settings = referenceSettings unit
  padding = settings.wordPadding
  spaced = padding <> attachmentSpacing style Secondary
  hair = sixteenthOfEm settings
  gapBetween placed next =
    positionOf (fit hair placed next) <> negateUnits padding
  positionOf fitted = maybe spaced (max spaced) fitted

-- | The fixtures' settings, whose text gap of 400 keeps every word's
-- | descenders (320) off its own slant, with a word padding of an em,
-- | 1600, so that a phrase's horizontal reaches that far past the words
-- | standing on it.
widePadding ∷ Settings
widePadding = fixtureSettings { wordPadding = fromInt 1600 }

-- | How far, in the bands both occupy, the left of "on"'s slant lies right
-- | of the end of the first phrase's horizontal ("atmosphere" stands on
-- | it), with `widePadding`: the two strokes the fit brings closest. The
-- | long object puts the fit past the attachment spacing. The second
-- | phrase has nothing left of its slant's stroke, its word's descenders
-- | included. The slant leans right 300 across a band, so in the bands
-- | above the junction's, where the object's words stand (1680 high,
-- | within five bands in all), it lies at most 1500 further left, while
-- | the words end 1600 short of the horizontal's end. The least such gap.
horizontalGap ∷ Drawing → Maybe BigInt
horizontalGap drawing = do
  first ← labelNamed "in" drawing
  horizontal ← horizontalOf widePadding.textGap drawing first
  second ← labelNamed "on" drawing
  slant ← ownSlant widePadding.textGap drawing second
  line ← strokeRectangle horizontal
  stroke ← strokeRectangle slant
  minimum (gapsBetween (measured line) (measured stroke))
  where
  measured = extentOf widePadding.bandHeight

phraseFragment ∷ Branch → Either String Fragment
phraseFragment branch = do
  style ← checkedStyle (referenceSettings unit)
  lmap show (branchFragment style branch)

-- | Whether the fragment's extent is exactly the merge of the extents of
-- | its primitives, each taken from its polygon where it is drawn.
extentsAgree ∷ Fragment → Boolean
extentsAgree fragment = fragment.extent == drawnExtent fragment.primitives

drawnExtent ∷ Array Primitive → Extent
drawnExtent primitives = foldl merge noExtent
  (map (extentOf height) (Array.concatMap polygonsOf primitives))
  where
  height = (referenceSettings unit).bandHeight

-- | The polygons a primitive covers: a corner's two strokes and its
-- | mitered join.
polygonsOf ∷ Primitive → Array Polygon
polygonsOf primitive = case primitive of
  LabelPrimitive label → [ labelPolygon label ]
  CurvePrimitive curve → [ curveEnvelope curve ]
  _ → stroked
  where
  stroked = map segmentPolygon (segmentsOf primitive)
    <> map joinPolygon (joinsOf primitive)

joinPolygon ∷ Corner → Polygon
joinPolygon = fromMaybe [] <<< miterJoin

-- | A stroke's rectangle, in any direction layout draws, from the
-- | clearance oracle's own construction; none for any other.
segmentPolygon ∷ Segment → Polygon
segmentPolygon segment = fromMaybe [] (strokeRectangle segment)

-- | A level label's box, or a slanted one's.
labelPolygon ∷ Label → Polygon
labelPolygon label
  | label.direction == rightward =
      levelTextPolygon (sizeOf label.text) label.start
  | otherwise = slantedTextPolygon (sizeOf label.text) label.start

sizeOf ∷ String → { advance ∷ Units, ascent ∷ Units, descent ∷ Units }
sizeOf text =
  { advance: fromBigInt (maybe zero identity (advanceIn referenceMetrics text))
  , ascent: fromInt 1280
  , descent: fromInt 320
  }
