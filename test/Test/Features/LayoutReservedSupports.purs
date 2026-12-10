-- | A ray meets the stroke it starts on, and a phrase's object fits by
-- | all it reserves (P3-T02a; review 3):
-- |
-- | - "on chairs", a ray down from the object's line under "chairs": the
-- |   horizontal it starts on, carried as its support, and only then, is
-- |   no crossing, and the phrase is drawn (F2; review 4, F1);
-- | - a fork with a ray down from its lower conjunct's line: the line the
-- |   fork draws there, carried as its support, and only then, is no
-- |   crossing, and the body is drawn (F2; review 4, F1);
-- | - "in town", the preposition's adverb "just" and the object "town"
-- |   each with a shelf interval: the object moves right until its
-- |   anchor's column lies the gap after the adverb's interval (F4);
-- |   and "just" and the phrase's adverb "quickly": one interval ends
-- |   the gap before the other (review 4, F4).
module Test.Features.LayoutReservedSupports
  ( layoutReservedSupportsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), isLeft)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Part(..), PhraseBranch, Role(..), Slot)
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Offset(..)
  , Point
  , displace
  , divideRoundingDown
  , fromInt
  , offsetBetween
  )
import Domain.Shear
  ( Heading(..)
  , ShelfInterval
  , connectorReach
  , fromUnits
  , negateSheared
  , rayOn
  , shearPoint
  )
import Domain.Translation (translateTenths)
import Features.Layout.Branch (measuresOf)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.ForkDraw (bodyOf)
import Features.Layout.ForkFrame (Frame)
import Features.Layout.Leg (Support(..))
import Features.Layout.Phrase (Measures, hungPhrase)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)
import Features.Layout.Within (topOf)
import Test.ConnectorLines (linesAt, linesUnder)
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements (boxFragment, connectorWidth)
import Test.Generators (at)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutReservedSupportsSpec ∷ Spec Unit
layoutReservedSupportsSpec =
  describe "Features.Layout, a ray on its own line, an object's shelf" do
    it "draws \"on chairs\" with a ray down from the object's line"
      $ deferred \_ → onChairs true `shouldEqual` Right (Right 1)
    it "refuses \"on chairs\" when the ray does not carry that line"
      $ deferred \_ → (isLeft <$> onChairs false) `shouldEqual` Right true
    it "draws a fork with a ray down from its lower conjunct's line"
      $ deferred \_ → forkOnLine true `shouldEqual` Right (Right 1)
    it "refuses the fork when the ray does not carry that line"
      $ deferred \_ → (isLeft <$> forkOnLine false) `shouldEqual` Right true
    it "moves a phrase's object right until its shelf clears the adverb's"
      $ deferred \_ → shelvesApart unit `shouldEqual` Right (Right true)
    it "sets a phrase's adverb off until its shelf clears the preposition's"
      $ deferred \_ → adverbShelves unit `shouldEqual` Right (Right true)

-- | "on chairs" hung at the origin, the object given a ray down from the
-- | middle of its line, carrying the phrase's horizontal there as its
-- | support, or nothing (review 4, F1): how many rays the phrase keeps.
-- | The horizontal is the one the phrase draws hung without the ray,
-- | brought into the object's own coordinates by where its label went.
onChairs ∷ Boolean → Either String (Either LayoutFailure Int)
onChairs supported = do
  style ← force referenceStyle
  let branch = phrase "on" "chairs"
  plain ← lmap show (hungAt style (plainMeasures style) branch)
  let
    named fragment = linesUnder "chairs" plain (middle fragment) fragment
    lines fragment = if supported then named fragment else []
    ray fragment =
      rayOn Downward (connectorWidth style) (middle fragment) (lines fragment)
    measures = objectWith (\fragment → fragment { rays = [ ray fragment ] })
      (plainMeasures style)
  pure (Array.length <<< _.rays <$> hungAt style measures branch)

-- | A closing fork's body: lines at -400 and 400 from 0 to 2000, its apex
-- | at (2600, 0), its joiner at x = 2800; the upper conjunct a box from
-- | (0, -300) to (1800, 20), the lower one from (0, -300) to (1000, 20)
-- | with a ray down from (500, 0), on the line the fork draws once it is
-- | lowered to 400, carrying that line as its support, or nothing (review
-- | 4, F1): how many rays the body keeps. The line is the one the body
-- | draws without the ray, moved up the 400 the conjunct goes down.
forkOnLine ∷ Boolean → Either String (Either LayoutFailure Int)
forkOnLine supported = do
  style ← force referenceStyle
  let
    upper = boxFragment style 0 (-300) 1800 20
    lower = boxFragment style 0 (-300) 1000 20
    body = bodyOf style { role: Secondary, joinerRole: Connector }
      closingFrame
  plain ← lmap show (body [ upper, lower ])
  let
    raised = Offset { x: fromInt 0, y: fromInt (-400) }
    named = map (translateTenths raised) <$> linesAt (at 500 400) plain
    lines = if supported then named else []
    rayed = lower
      { rays = [ rayOn Downward (connectorWidth style) (at 500 0) lines ] }
  pure (Array.length <<< _.rays <$> body [ upper, rayed ])

closingFrame ∷ Frame
closingFrame =
  { lines: [ lineAt (-400), lineAt 400 ]
  , joiner: { x: fromInt 2800, top: fromInt (-400), bottom: fromInt 400 }
  , opening: Nothing
  , closing: Just (fromInt 2600)
  , labels: []
  , link: Nothing
  }
  where
  lineAt y =
    { y: fromInt y, from: fromInt 0, to: fromInt 2000, gaps: [], outer: true }

-- | "in town" with "just" on the preposition's slant, "just" given a shelf
-- | interval 20000 units long from its left anchor's u, far past where
-- | "town" stands unmoved, and "town" one 1000 long from its line's
-- | middle: whether, as drawn, the object's interval, less its reach,
-- | starts the gap after the adverb's ends (review 3, F4).
shelvesApart ∷ Unit → Either String (Either LayoutFailure Boolean)
shelvesApart _ = do
  style ← force referenceStyle
  let
    measures = adverbWith (shelved style 20000 _.anchors.left)
      (objectWith (shelved style 1000 middle) (plainMeasures style))
    branch = (phrase "in" "town") { dependents = [ slant "just" ] }
  pure (apart style <<< _.shelf <$> hungAt style measures branch)

-- | "in town" with "just" on the preposition's slant and "quickly" on the
-- | whole phrase, each given a shelf interval 20000 units long from its
-- | left anchor's u (review 4, F4): whether, as drawn, one of the two
-- | ends the gap, and the other's reach, before the other starts.
adverbShelves ∷ Unit → Either String (Either LayoutFailure Boolean)
adverbShelves _ = do
  style ← force referenceStyle
  let
    measures = adverbWith (shelved style 20000 _.anchors.left)
      (plainMeasures style)
    branch = (phrase "in" "town")
      { dependents = [ slant "just" ], phraseDependents = [ slant "quickly" ] }
  pure (eitherWay style <<< _.shelf <$> hungAt style measures branch)

-- | Whether there are two intervals, and one ends the gap before the
-- | other starts, less its reach.
eitherWay ∷ Style → Array ShelfInterval → Boolean
eitherWay style intervals =
  Array.any inOrder [ intervals, Array.reverse intervals ]
  where
  inOrder pair = case pair of
    [ first, second ] → endsBefore style first second
    _ → false

-- | Whether the longer interval, the adverb's, ends the gap before the
-- | shorter, the object's, starts, less its reach.
apart ∷ Style → Array ShelfInterval → Boolean
apart style intervals = case Array.sortWith lengthOf intervals of
  [ object, adverb ] → endsBefore style adverb object
  _ → false
  where
  lengthOf interval = interval.right <> negateSheared interval.left

-- | Whether the first interval ends the gap before the second starts,
-- | less the second's reach.
endsBefore ∷ Style → ShelfInterval → ShelfInterval → Boolean
endsBefore style first second =
  first.right <> fromUnits (sixteenthOfEm (settingsOf style))
    <= second.left <> negateSheared second.reach

-- | The fragment with a shelf interval of the length given, in units,
-- | from the u of the point it picks.
shelved ∷ Style → Int → (Fragment → Point) → Fragment → Fragment
shelved style length pick fragment = fragment
  { shelf =
      [ { left: start
        , right: start <> fromUnits (fromInt length)
        , reach: connectorReach (connectorWidth style)
        }
      ]
  }
  where
  start = (shearPoint (pick fragment)).u

-- | The measures with the object's fragment changed as given.
objectWith ∷ (Fragment → Fragment) → Measures → Measures
objectWith change measures = measures { slotAt = slotAt }
  where
  slotAt precision role point part = changed <$>
    measures.slotAt precision role point part
  changed parts = parts { fragment = change parts.fragment }

-- | The measures with every slant hung changed as given.
adverbWith ∷ (Fragment → Fragment) → Measures → Measures
adverbWith change measures = measures { hang = hang }
  where
  hang hanging branch = changedIf branch <$> measures.hang hanging branch
  changedIf branch fragment = case branch of
    Slant _ → change fragment
    _ → fragment

plainMeasures ∷ Style → Measures
plainMeasures style = measuresOf (topOf style) Nothing

hungAt ∷ Style → Measures → PhraseBranch → Either LayoutFailure Fragment
hungAt style measures = hungPhrase measures style
  { attachment: at 0 0, role: Secondary, support: UnderWords }

-- | Midway along the fragment's line, rounded down to a whole unit.
middle ∷ Fragment → Point
middle fragment = displace fragment.anchors.left (Offset half)
  where
  Offset whole = offsetBetween fragment.anchors.left fragment.anchors.right
  half = { x: divideRoundingDown whole.x 2, y: divideRoundingDown whole.y 2 }

phrase ∷ String → String → PhraseBranch
phrase preposition object =
  { role: Secondary
  , preposition
  , dependents: []
  , object: Plain (word object)
  , phraseDependents: []
  }

word ∷ String → Slot
word text =
  { words: NonEmptyArray.singleton text, branches: [], appositive: Nothing }

slant ∷ String → Branch
slant text = Slant { role: Secondary, word: text, dependents: [] }
