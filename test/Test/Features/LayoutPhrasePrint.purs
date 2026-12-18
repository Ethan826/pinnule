module Test.Features.LayoutPhrasePrint (layoutPhrasePrintSpec) where

import Prelude

import Data.Array as Array

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Slot
  )
import Domain.Geometry (Offset(..), displace, fromInt)
import Domain.Primitive (Drawing, rightward)
import Domain.TextMetrics (TextMetrics, mkLength)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.LayoutFixtures (laidOut)
import Test.LayoutLegChecks (labelNamed, levelLegs, ownSlant)
import Test.LayoutDiagrams (segmentsOf)
import Test.Metrics (advanceIn, descendingMetrics, fixedMetrics)
import Test.Overlap (strokeRectangle, textQuadrilateral)
import Test.PhraseChecks (clearBy, horizontalOf, movedSegment, xOf, yOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutPhrasePrintSpec ∷ Spec Unit
layoutPhrasePrintSpec = describe "Features.Layout, print phrase geometry" do
  it "rounds the upright tail depth up from the line center at both scales"
    $ deferred \_ → do
        tailAt 1600 (fixedMetrics 1600) [] [] `shouldEqual` depth 728
        tailAt 16000 (fixedMetrics 16000) [] [] `shouldEqual` depth 7280
        -- 0.65 × 1200 = 780. At 56 units per step, 14 steps reach 784.
        tailAt 1600 (taller 1200) [] [] `shouldEqual` depth 784
        -- 0.65 × 1150 = 747.5. Nearest gives 13 steps, ceiling gives 14.
        tailAt 1600 (taller 1150) [] [] `shouldEqual` depth 784
  it "keeps the first whole-phrase adverb's corner and the second's leg"
    $ deferred \_ → do
        tailAt 1600 (fixedMetrics 1600) [] [ plain "only" ]
          `shouldEqual` depth 0
        continuation unit `shouldEqual` Right (Just (BigInt.fromInt 448))
  it "keeps the tail when the preposition alone has an adverb"
    $ deferred \_ →
        tailAt 1600 (fixedMetrics 1600) [ plain "just" ] []
          `shouldEqual` depth 728
  it "centers the object's advance from the junction, after the inset"
    $ deferred \_ →
        centerAt 1600 (fixedMetrics 1600) [] `shouldEqual` Right (Just true)
  it "keeps the object's advance off center with a whole-phrase adverb"
    $ deferred \_ →
        centerAt 1600 (fixedMetrics 1600) [ plain "only" ]
          `shouldEqual` Right (Just false)
  it "centers the modifier attachments with the required end insets"
    $ deferred \_ →
        modifierCenter unit `shouldEqual` Right (Just true)
  it "counts the second slant of a coordination in the modifier center"
    $ deferred \_ →
        coordinationCenter unit `shouldEqual` Right (Just true)
  it "moves the modifier group the least distance past a descender"
    $ deferred \_ → do
        descendantClearance unit `shouldEqual` Right (Just [ true, false ])
        centerAt 1600 descending [] `shouldEqual` Right (Just true)
  where
  depth = Right <<< Just <<< BigInt.fromInt
  taller height = metrics
    { tallLetter = fromMaybe metrics.tallLetter (mkLength (fromInt height)) }
    where
    metrics = fixedMetrics 1600

descending ∷ TextMetrics
descending = descendingMetrics
  [ Tuple "i" { left: 500, right: 700, depth: 320 } ]

descendantClearance ∷ Unit → Either String (Maybe (Array Boolean))
descendantClearance _ = readClearance <$> drawnAt 1600 descending [] []
  where
  readClearance drawing = do
    word ← labelNamed "hills" drawing
    modifier ← labelNamed "dark" drawing >>= ownSlant gap drawing
    stroke ← strokeRectangle modifier
    earlier ← strokeRectangle (movedSegment (along (-1)) modifier)
    ink ← textQuadrilateral
      { start: displace word.start (along 1460)
      , direction: rightward
      , advance: BigInt.fromInt 200
      , above: zero
      , below: BigInt.fromInt 320
      }
    pure
      [ clearBy (BigInt.fromInt 100) stroke ink
      , clearBy (BigInt.fromInt 100) earlier ink
      ]
  along x = Offset { x: fromInt x, y: fromInt 0 }
  gap = (settingsAt (fromInt 1600)).textGap

modifierCenter ∷ Unit → Either String (Maybe Boolean)
modifierCenter _ = readAttachments <$> drawnAt 1600 (fixedMetrics 1600) [] []
  where
  readAttachments drawing = do
    preposition ← labelNamed "below" drawing
    horizontal ← horizontalOf gap drawing preposition
    first ← labelNamed "dark" drawing >>= ownSlant gap drawing
    last ← labelNamed "high" drawing >>= ownSlant gap drawing
    let leading = xOf first.from - xOf horizontal.from
    let trailing = xOf horizontal.to - xOf last.from
    pure
      ( leading >= BigInt.fromInt 784 && trailing >= BigInt.fromInt 717
          && leading - trailing <= BigInt.fromInt 2
          && trailing - leading <= BigInt.fromInt 2
      )
  gap = (settingsAt (fromInt 1600)).textGap

continuation ∷ Unit → Either String (Maybe BigInt)
continuation _ = readEnd <$> drawnAt 1600 (fixedMetrics 1600) []
  [ plain "only", plain "also" ]
  where
  readEnd drawing = do
    below ← labelNamed "below" drawing >>= ownSlant gap drawing
    also ← labelNamed "also" drawing >>= ownSlant gap drawing
    leg ← Array.find (endsAt also.from) (levelLegs drawing)
    -- ceil(0.46 × 1120 / 65) = 8 steps, reaching 8 × 56 units down.
    pure (yOf below.to - yOf leg.from)
  gap = (settingsAt (fromInt 1600)).textGap
  endsAt point leg = leg.to == point

coordinationCenter ∷ Unit → Either String (Maybe Boolean)
coordinationCenter _ = readCenter <$> drawnWith 1600 (fixedMetrics 1600) []
  []
  [ coordination ]
  where
  coordination = Coordination
    { role: Secondary
    , joinerRole: Connector
    , first: plain "dark"
    , rest: NonEmptyArray.singleton { joiner: "and", branch: plain "high" }
    }
  readCenter drawing = do
    preposition ← labelNamed "below" drawing
    horizontal ← horizontalOf gap drawing preposition
    let
      attachments = Array.sort
        ( map (xOf <<< _.from)
            (Array.filter (hangsFrom horizontal) (segmentsOf drawing))
        )
    first ← Array.head attachments
    last ← Array.last attachments
    let leading = first - xOf horizontal.from
    let trailing = xOf horizontal.to - last
    pure
      ( Array.length attachments == 2
          && leading >= BigInt.fromInt 784
          && trailing >= BigInt.fromInt 717
          && leading - trailing <= BigInt.fromInt 2
          && trailing - leading <= BigInt.fromInt 2
      )
  gap = (settingsAt (fromInt 1600)).textGap
  hangsFrom horizontal top = yOf top.from == yOf horizontal.from
    && yOf top.to > yOf top.from
    && xOf top.to > xOf top.from

tailAt
  ∷ Int
  → TextMetrics
  → Array Branch
  → Array Branch
  → Either String (Maybe BigInt)
tailAt scale metrics dependents phraseDependents =
  readTail <$> drawnAt scale metrics dependents phraseDependents
  where
  readTail drawing = do
    preposition ← labelNamed "below" drawing
    slant ← ownSlant gap drawing preposition
    horizontal ← horizontalOf gap drawing preposition
    pure (yOf slant.to - yOf horizontal.from)
  gap = (settingsAt (fromInt scale)).textGap

centerAt ∷ Int → TextMetrics → Array Branch → Either String (Maybe Boolean)
centerAt scale metrics phraseDependents =
  readCenter <$> drawnAt scale metrics [] phraseDependents
  where
  readCenter drawing = do
    preposition ← labelNamed "below" drawing
    horizontal ← horizontalOf gap drawing preposition
    object ← labelNamed "hills" drawing
    advance ← advanceIn metrics "hills"
    let
      difference = two * xOf object.start + advance - xOf horizontal.from
        - xOf horizontal.to
    pure (difference >= negate two && difference <= two)
  gap = (settingsAt (fromInt scale)).textGap
  two = BigInt.fromInt 2

drawnAt
  ∷ Int → TextMetrics → Array Branch → Array Branch → Either String Drawing
drawnAt scale metrics dependents phraseDependents =
  drawnWith scale metrics dependents phraseDependents
    [ plain "dark", plain "high" ]

drawnWith
  ∷ Int
  → TextMetrics
  → Array Branch
  → Array Branch
  → Array Branch
  → Either String Drawing
drawnWith scale metrics dependents phraseDependents modifiers = do
  style ← lmap show checked
  laidOut style diagram
  where
  settings = (settingsAt (fromInt scale)) { wordPadding = fromInt 1 }
  checked = mkStyle metrics settings ∷ Either (Variant (StyleErrors ())) Style
  diagram = ClauseDiagram
    { role: Primary
    , first: Plain (slot "birds" [])
    , rest:
        [ { divider: SubjectPredicate Primary
          , slot: Plain (slot "fly" [ phrase ])
          }
        ]
    }
  phrase = Phrase
    { role: Secondary
    , preposition: "below"
    , dependents
    , object: Plain (slot "hills" modifiers)
    , phraseDependents
    }

slot ∷ String → Array Branch → Slot
slot word branches =
  { words: NonEmptyArray.singleton word
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

plain ∷ String → Branch
plain word = Slant { role: Secondary, word, dependents: [] }
