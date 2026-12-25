-- | Corpus forks, with the fixed reference metric (P2-T04 ruling 4).
-- | - C17: the subject closes into the divider; the predicate opens after
-- |   it and closes before the object divider; the object opens after
-- |   that; one joiner per fork, the predicate's on its opening side, the
-- |   subject's on its closing side. The subject's arms are gentle and
-- |   the arms of its two opening forks run along (3, ±4).
-- | - C19 and S01: only the outer conjuncts have arms; an inner line ends
-- |   at the joiner; "Every" and "Anxious" hang between the subject's apex
-- |   and the divider, and C19's phrase between the object divider and the
-- |   object's apex.
-- | - C11: "Both" reads down the page on the apex side of "and".
-- | - S02: a compound object stands wholly below the line it hangs from.
module Test.Features.LayoutForks (layoutForksSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Foldable (all)
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (fromInt, toBigInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing, Label, Segment, downward)
import Domain.TextMetrics (lengthUnits)
import Effect.Aff (Aff)
import Features.Layout.Style (settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CompoundAnalyses
  ( anxiousWives
  , bothFriendAndFoe
  , cottonGrows
  , everyStalk
  , jamesAndJohn
  )
import Test.Deferred (deferred)
import Test.ForkReading
  ( armRuns
  , closingArms
  , crossingUprights
  , dashedLevels
  , joinersOf
  , labelNamed
  , levelSolid
  , risingSegments
  , standingUprights
  , threeFour
  , upperOpeningCorners
  , xOf
  , yOf
  )
import Test.LayoutFixtures (drawn)
import Test.LayoutLegChecks (ownSlant)
import Test.Metrics (referenceMetrics)
import Test.PhraseChecks (horizontalOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutForksSpec ∷ Spec Unit
layoutForksSpec = describe "Features.Layout, forks worked" do
  it "C17: closes, opens and closes, and opens about the dividers" do
    withDrawing jamesAndJohn (shows c17Facts c17Expected)
  it "C17: puts each joiner on its side: closing, then opening" do
    withDrawing jamesAndJohn (shows joinerSides bothSides)
  it "C19 and S01: give arms to the outer conjuncts only" do
    withDrawing everyStalk (shows armCount 2)
    withDrawing anxiousWives (shows armCount 2)
  it "S01: ends the inner line at the joiner" do
    withDrawing anxiousWives (shows innerEndsAtJoiner (Just true))
  it "C19 and S01: hang the shared modifier between apex and divider" do
    withDrawing everyStalk (shows (sharedBetween "Every") true)
    withDrawing anxiousWives (shows (sharedBetween "Anxious") true)
  it "C19: hangs the shared phrase between object divider and apex" do
    withDrawing everyStalk (shows phraseOnObjectSegment true)
  it "C11: writes Both down the page, apex side of and, linked by a dash" do
    withDrawing bothFriendAndFoe (shows correlativeFacts correlated)
  it "C11: links Both to and over half an em, a hair from each box" do
    withDrawing bothFriendAndFoe (shows linkWorked (Just c11Link))
  it "S02: keeps the compound object below the line the phrase hangs from" do
    withDrawing cottonGrows (shows objectsBelow [ true, true, true ])
  where
  c17Expected =
    { subjectClosesBeforeDivider: true
    , predicateOpensAfterDivider: true
    , predicateClosesBeforeObjectDivider: true
    , objectOpensAfterObjectDivider: true
    , joiners: 3
    , armsAlongThreeFour: true
    }
  bothSides = Just { subject: true, predicate: true }
  c11Link = { length: BigInt.fromInt 800, fromAnd: hair, toBoth: hair }
  correlated = { downward: true, apexSide: Just true, linked: true }
  armCount drawing = Array.length (closingArms drawing)
  innerEndsAtJoiner drawing =
    map (endsAt drawing) (Array.head (joinersOf drawing))
  objectsBelow drawing = Array.mapMaybe (clearBelowLine drawing)
    [ "Egypt", "India", "United States" ]

-- | The fact read from the drawing is the one expected.
shows ∷ ∀ a. Eq a ⇒ Show a ⇒ (Drawing → a) → a → Drawing → Aff Unit
shows fact expected drawing = fact drawing `shouldEqual` expected

-- | The analysis drawn at the reference settings, its first alternative.
withDrawing ∷ Analysis → (Drawing → Aff Unit) → Aff Unit
withDrawing analysis use = deferred \_ →
  either fail useFirst (drawn (settingsAt (fromInt 1600)) analysis)
  where
  useFirst drawings = maybe (fail "no drawing") use (Array.head drawings)

c17Facts
  ∷ Drawing
  → { subjectClosesBeforeDivider ∷ Boolean
    , predicateOpensAfterDivider ∷ Boolean
    , predicateClosesBeforeObjectDivider ∷ Boolean
    , objectOpensAfterObjectDivider ∷ Boolean
    , joiners ∷ Int
    , armsAlongThreeFour ∷ Boolean
    }
c17Facts drawing =
  { subjectClosesBeforeDivider: before closingApexes subjectDividers
  , predicateOpensAfterDivider: before subjectDividers (Array.take 1 opening)
  , predicateClosesBeforeObjectDivider:
      before (Array.take 1 opening) risingEnds
        && before risingEnds objectDividers
  , objectOpensAfterObjectDivider: before objectDividers (Array.drop 1 opening)
  , joiners: Array.length (joinersOf drawing)
  , armsAlongThreeFour: all threeFour (armRuns drawing)
  }
  where
  closingApexes = Array.nub (map (xOf <<< _.to) (closingArms drawing))
  subjectDividers = map (xOf <<< _.from) (crossingUprights drawing)
  objectDividers = map (xOf <<< _.from) (standingUprights drawing)
  opening = Array.sort (map (xOf <<< _.from) (upperOpeningCorners drawing))
  risingEnds = Array.nub (map (xOf <<< _.to) (risingSegments drawing))

-- | Whether the subject's joiner lies before its apex, and the
-- | predicate's nearer its opening apex than its closing one.
joinerSides ∷ Drawing → Maybe { subject ∷ Boolean, predicate ∷ Boolean }
joinerSides drawing = do
  subjectJoiner ← Array.index joiners 0
  predicateJoiner ← Array.index joiners 1
  subjectApex ← Array.head (map (xOf <<< _.to) (closingArms drawing))
  opening ← Array.head opens
  closing ← Array.head (map (xOf <<< _.to) (risingSegments drawing))
  pure
    { subject: subjectJoiner < subjectApex
    , predicate: predicateJoiner - opening < closing - predicateJoiner
    }
  where
  joiners = Array.sort (map (xOf <<< _.from) (joinersOf drawing))
  opens = Array.sort (map (xOf <<< _.from) (upperOpeningCorners drawing))

-- | Whether some solid level line ends at the joiner's x.
endsAt ∷ Drawing → Segment → Boolean
endsAt drawing joiner = Array.any atJoiner (levelSolid drawing)
  where
  atJoiner segment = xOf segment.to == xOf joiner.from

-- | Whether the label's start lies between the subject's apex and the
-- | subject divider.
sharedBetween ∷ String → Drawing → Boolean
sharedBetween word drawing = maybe false within do
  label ← labelNamed word drawing
  apex ← Array.head (map (xOf <<< _.to) (closingArms drawing))
  divider ← Array.head (map (xOf <<< _.from) (crossingUprights drawing))
  pure { x: xOf label.start, apex, divider }
  where
  within found = found.apex < found.x && found.x < found.divider

-- | Whether a phrase's slant leaves the baseline between the object
-- | divider and the object fork's opening apex.
phraseOnObjectSegment ∷ Drawing → Boolean
phraseOnObjectSegment drawing = maybe false hasPhrase do
  divider ← Array.head (map (xOf <<< _.from) (standingUprights drawing))
  apex ← Array.last
    (Array.sort (map (xOf <<< _.from) (upperOpeningCorners drawing)))
  pure { divider, apex }
  where
  hasPhrase found = maybe false (leavesBetween found) do
    label ← labelNamed "beyond" drawing
    slant ← ownSlant gap drawing label
    horizontal ← horizontalOf gap drawing label
    pure { slant, horizontal }
  gap = (settingsAt (fromInt 1600)).textGap
  leavesBetween found phrase = yOf phrase.slant.from == zero
    && found.divider < xOf phrase.slant.from
    && xOf phrase.slant.from < found.apex
    && yOf phrase.horizontal.from > zero

correlativeFacts
  ∷ Drawing
  → { downward ∷ Boolean, apexSide ∷ Maybe Boolean, linked ∷ Boolean }
correlativeFacts drawing =
  { downward: map _.direction both == Just downward
      && map _.direction conjunction == Just downward
  , apexSide: (>) <$> map startX both <*> map startX conjunction
  , linked: maybe false linkedBetween (pairOf <$> conjunction <*> both)
  }
  where
  both = labelNamed "Both" drawing
  conjunction = labelNamed "and" drawing
  startX label = xOf label.start
  linkedBetween pair = Array.any (betweenLabels pair) (dashedLevels drawing)
  betweenLabels pair segment = xOf pair.left.start < xOf segment.from
    && xOf segment.to < xOf pair.right.start

-- | The correlative's dashed line worked from its derivation (owner
-- | ruling R2 (b)): its length, half an em, 8 × 100 at 1600; and how far
-- | it starts past the right of "and"'s box, the start plus the ascent of
-- | a label reading down the page, and ends before the left of "Both"'s,
-- | the start less the descent: a hair, an em / 16, each.
linkWorked
  ∷ Drawing
  → Maybe { length ∷ BigInt, fromAnd ∷ BigInt, toBoth ∷ BigInt }
linkWorked drawing = do
  both ← labelNamed "Both" drawing
  conjunction ← labelNamed "and" drawing
  link ← Array.head (dashedLevels drawing)
  pure
    { length: xOf link.to - xOf link.from
    , fromAnd: xOf link.from - (xOf conjunction.start + ascent)
    , toBoth: (xOf both.start - descent) - xOf link.to
    }
  where
  ascent = toBigInt (lengthUnits referenceMetrics.ascent)
  descent = toBigInt (lengthUnits referenceMetrics.descent)

-- | An em / 16 at 1600.
hair ∷ BigInt
hair = BigInt.fromInt 100

-- | Whether the label's box top lies an em / 16 and half a Primary
-- | stroke below y = 0.
clearBelowLine ∷ Drawing → String → Maybe Boolean
clearBelowLine drawing word = belowBy <$> labelNamed word drawing
  where
  ascent = toBigInt (lengthUnits referenceMetrics.ascent)
  belowBy label = yOf label.start - ascent >= BigInt.fromInt 175

-- | The pair of labels as left and right.
pairOf ∷ Label → Label → { left ∷ Label, right ∷ Label }
pairOf left right = { left, right }

-- | Whether there are some of each, and every one of the first lies
-- | left of every one of the second.
before ∷ Array BigInt → Array BigInt → Boolean
before lefts rights = not (Array.null lefts) && not (Array.null rights)
  && all leftOfAll lefts
  where
  leftOfAll left = all (left < _) rights
