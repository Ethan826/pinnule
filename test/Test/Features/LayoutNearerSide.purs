-- | A group of modifiers that cannot hang centered moves to the nearer
-- | side (G4c ruling 2): the clear whole position nearest the exact
-- | midpoint, measured in half units before any rounding, the right one
-- | when both are as near. Positions are given twice over, so that a
-- | midpoint half a unit off the whole stays exact.
module Test.Features.LayoutNearerSide (layoutNearerSideSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (minimumBy)
import Data.Maybe (Maybe(..))
import Data.Ord (abs)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Branch(..), Diagram, Part(..), Port(..), Role(..))
import Domain.Geometry (fromInt)
import Features.Layout.Descenders (Forbidden)
import Features.Layout.NearerSide (nearestClear)
import Test.Deferred (deferred)
import Test.DescendersLayout
  ( drawnWith
  , faultsOf
  , ink
  , objectSlants
  , relativeXs
  , subjectOf
  , whole
  )
import Test.LayoutDiagrams (clause, slotOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutNearerSideSpec ∷ Spec Unit
layoutNearerSideSpec = describe "Features.Layout, the nearer side" do
  searchSpec
  slotSpec

searchSpec ∷ Spec Unit
searchSpec = describe "the nearest clear position" do
  it "stays at the midpoint when it is whole and clear" $ deferred \_ →
    nearestClear (fromInt 8) [ openInterval 5 7 ] `shouldEqual` fromInt 4
  it "moves left when the left side is nearer" $ deferred \_ →
    -- (3, 6) forbids 4 and 5; 3 is one away from 4, 6 two away.
    nearestClear (fromInt 8) [ openInterval 3 6 ] `shouldEqual` fromInt 3
  it "moves right when the right side is nearer" $ deferred \_ →
    -- (2, 5) forbids 3 and 4; 5 is one away from 4, 2 two away.
    nearestClear (fromInt 8) [ openInterval 2 5 ] `shouldEqual` fromInt 5
  it "goes right when both sides are as near" $ deferred \_ →
    -- (3, 5) forbids 4 alone; 3 and 5 are each one away.
    nearestClear (fromInt 8) [ openInterval 3 5 ] `shouldEqual` fromInt 5
  it "goes right from a half-unit midpoint between two clear positions"
    $ deferred \_ →
        nearestClear (fromInt 7) [] `shouldEqual` fromInt 4
  it "picks the truly nearer side of a half-unit midpoint" $ deferred \_ →
    -- The midpoint is 2.5 and (2, 4) forbids 3: 2 is half a unit away
    -- and 4 one and a half. Rounding 2.5 up to 3 first would make the
    -- two as near, and the tie would take 4.
    nearestClear (fromInt 5) [ openInterval 2 4 ] `shouldEqual` fromInt 2
  it "agrees with counting both ways, for every small case" $ deferred \_ →
    Array.filter disagrees smallCases `shouldEqual` []
  where
  disagrees small =
    Just
      ( nearestClear (fromInt small.twice)
          (map forbiddenOf small.forbidden)
      ) /= map fromInt (counted small)
  forbiddenOf interval = openInterval interval.after interval.before

slotSpec ∷ Spec Unit
slotSpec = describe "a slot's group" do
  it "moves left of a descender when the left side is nearer" $ deferred \_ →
    -- "xxga" advances 3840, so the slant hangs centered at 1920 after
    -- the word's start, where g's box, 1920 to 2880 and from the
    -- baseline at -225 to 95 below the line, begins. To its right the
    -- slant clears at 2880 + 133 = 3013, 1093 away. To its left the
    -- slant's half width, 37.5, and the margin, 100, must lie between
    -- its center line and the box's lower left corner across the slant:
    -- 56 (1920 - x) - 33 × 95 >= 65 × 137.5, so x <= 1704, 216 away.
    map (relativeXs "xxga") (drawnWith gInk (subjectOf "xxga" [ "m" ]))
      `shouldEqual` Right (Just [ whole 1704 ])
  it "draws the case with no fault" $ deferred \_ →
    faultsOf gInk (subjectOf "xxga" [ "m" ]) `shouldEqual` Right []
  it "moves a phrase's object's group left in the same way" $ deferred \_ →
    -- On the light horizontal the baseline stands 188 above the line's
    -- center, so g's box reaches 132 below it: 56 (1920 - x) - 33 × 132
    -- >= 65 × 137.5 gives x <= 1682, 238 left of the center, where the
    -- right side is again 1093 away.
    map (objectSlants "xxga") (drawnWith gInk (phraseWith "xxga" [ "m" ]))
      `shouldEqual` Right (Just [ whole 1682 ])
  it "draws the phrase with no fault" $ deferred \_ →
    faultsOf gInk (phraseWith "xxga" [ "m" ]) `shouldEqual` Right []
  where
  gInk = [ ink "g" 0 960 ]

-- | "v" with "in" and the object given hanging from it, the object with
-- | the modifiers given.
phraseWith ∷ String → Array String → Diagram
phraseWith object modifiers = clause (slotOf "s" [])
  { words: NonEmptyArray.singleton "v"
  , branches:
      [ Phrase
          { role: Secondary
          , preposition: "in"
          , dependents: []
          , object: Plain (slotOf object modifiers)
          , phraseDependents: []
          }
      ]
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
  []

type Small =
  { twice ∷ Int, forbidden ∷ Array { after ∷ Int, before ∷ Int } }

-- | Every midpoint from -3 to 8 in half units with two intervals, each of
-- | whose ends lie from -3 to 13 and whose length is 1 to 5.
smallCases ∷ Array Small
smallCases = do
  twice ← Array.range (-6) 16
  first ← intervals
  second ← intervals
  pure { twice, forbidden: [ first, second ] }
  where
  intervals = do
    after ← Array.range (-3) 8
    length ← Array.range 1 5
    pure { after, before: after + length }

-- | The clear whole position whose double lies nearest the midpoint's,
-- | the greater of two as near, looked for one at a time among the
-- | positions from -10 to 25; every interval lies within them.
counted ∷ Small → Maybe Int
counted small = map fst' (minimumBy (comparing snd') scored)
  where
  scored = map scoredOf (Array.filter clear (Array.range (-10) 25))
  scoredOf position = Tuple position
    (Tuple (abs (2 * position - small.twice)) (negate position))
  clear position = not (Array.any (holds position) small.forbidden)
  holds position interval =
    interval.after < position && position < interval.before
  fst' (Tuple position _) = position
  snd' (Tuple _ score) = score

openInterval ∷ Int → Int → Forbidden
openInterval after before = { after: fromInt after, before: fromInt before }
