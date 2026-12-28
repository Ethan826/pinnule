-- | A last conjunct whose own word has a modifier hangs below the dashed
-- | line as every other conjunct does (owner's ruling R13, 2026-12-27),
-- | with the fixed metric and the fixtures' settings: "young and very
-- | old" and "in awe and just through town" under "sin". Its word stands
-- | from its slant's top as the first conjunct's does, both hung under
-- | the dash, and the dashed line records two strokes of each slant, the
-- | one above it and the one below. A modifier of the whole phrase,
-- | "only" in "only through town", hangs below the junction and does not
-- | count: that phrase hangs as it hangs alone, its slant one stroke.
module Test.Features.LayoutCoordinatedModified
  ( layoutCoordinatedModifiedSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (hush)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Diagram, Part(..), Role(..))
import Features.Layout.Style (Style)
import Test.CoordinatedLast
  ( alone
  , hungIn
  , joinedAfter
  , objectFrom
  , phraseOf
  , plain
  , withStyle
  )
import Test.CoordinationLayout (checkedOf)
import Test.Deferred (deferred)
import Test.LayoutDiagrams (slotOf)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCoordinatedModifiedSpec ∷ Spec Unit
layoutCoordinatedModifiedSpec =
  describe "Features.Layout, a last conjunct whose word is modified" do
    it "hangs \"very old\" below the dash, as \"young\"" $ deferred \_ →
      withStyle referenceMetrics \style → do
        let drawn = joinedAfter (plain "young") veryOld
        map _.word (hungIn style "old" drawn) `shouldEqual`
          map _.word (hungIn style "young" drawn)
        recordedSlants style drawn `shouldEqual` Just 4
    it "hangs \"just through town\" below the dash, as \"in awe\"" $
      deferred \_ → withStyle referenceMetrics \style → do
        let drawn = joinedAfter (phraseOf "in" "awe") justThrough
        map _.word (hungIn style "through" drawn) `shouldEqual`
          map _.word (hungIn style "in" drawn)
        recordedSlants style drawn `shouldEqual` Just 4
    it "hangs \"only through town\" as it hangs alone" $ deferred \_ →
      withStyle referenceMetrics \style → do
        let drawn = joinedAfter (phraseOf "in" "awe") onlyThrough
        map (const true) (hungIn style "through" drawn) `shouldEqual` Just true
        hungIn style "through" drawn `shouldEqual`
          hungIn style "through" (alone onlyThrough)
        objectFrom style "through" "town" drawn `shouldEqual`
          objectFrom style "through" "town" (alone onlyThrough)
        recordedSlants style drawn `shouldEqual` Just 3

-- | "old" with "very" on it.
veryOld ∷ Branch
veryOld = Slant { role: Secondary, word: "old", dependents: [ plain "very" ] }

-- | "through town" with "just" on its preposition.
justThrough ∷ Branch
justThrough = through [ plain "just" ] []

-- | "through town" with "only" on the whole phrase.
onlyThrough ∷ Branch
onlyThrough = through [] [ plain "only" ]

-- | "through town" with the modifiers of its preposition and of the
-- | whole phrase given.
through ∷ Array Branch → Array Branch → Branch
through dependents phraseDependents = Phrase
  { role: Secondary
  , preposition: "through"
  , object: Plain (slotOf "town" [])
  , dependents
  , phraseDependents
  }

-- | How many strokes the drawing's one dashed line records as crossing.
recordedSlants ∷ Style → Diagram → Maybe Int
recordedSlants style diagram = do
  checked ← hush (checkedOf style diagram)
  crossing ← Array.head checked.crossings
  pure (Array.length crossing.slants)
