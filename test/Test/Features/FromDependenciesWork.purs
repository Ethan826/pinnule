-- | How much the bridge does for phrases over compound objects nested in
-- | one another (P2-T06b review 3 F2): "Birds sing in birds of birds …
-- | and cats and cats", each phrase on the first conjunct of the compound
-- | object of the phrase before it, mapped three, six and nine deep, each
-- | array the mapping filters counted. Only the branch the coordination
-- | selects is mapped, so each level adds the same number of filters; a
-- | mapping that also read each phrase's object as a single noun phrase
-- | doubled the work at every level.
-- |
-- | The counts are exact: the mapping is deterministic, so any change to
-- | how often it filters shows here, and only their growth is pinned.
module Test.Features.FromDependenciesWork
  ( fromDependenciesWorkSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Traversable (traverse)
import Domain.Dependencies (Dependencies, SyntacticWord)
import Effect (Effect)
import Effect.Class (liftEffect)
import Test.Conllu.Built (codeAndCulprit, mapped, sentenceOf, word)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | The mapping's outcome, and how many arrays it filtered.
type Counted = { outcome ∷ String, calls ∷ Int }

foreign import countedFiltersImpl ∷ (Unit → String) → Effect Counted

-- | The depths mapped, each the same number of levels more than the one
-- | before.
depths ∷ Array Int
depths = [ 3, 6, 9 ]

fromDependenciesWorkSpec ∷ Spec Unit
fromDependenciesWorkSpec =
  describe "Features.FromDependencies, nested phrases, arrays filtered" do
    it "filters the same number more at each three levels" do
      counted ← liftEffect (traverse countedAt depths)
      growthOf counted `shouldEqual` evenGrowthOf counted

-- | The outcomes, and how much each count exceeds the one before.
type Growth = { outcomes ∷ Array String, steps ∷ Array Int }

growthOf ∷ Array Counted → Growth
growthOf counted =
  { outcomes: map _.outcome counted, steps: stepsOf (map _.calls counted) }

-- | Every mapping drawn, each step as large as the first.
evenGrowthOf ∷ Array Counted → Growth
evenGrowthOf counted =
  { outcomes: map (const "drawn") counted
  , steps: map (const (firstOf steps)) steps
  }
  where
  steps = (growthOf counted).steps

-- | The nested sentence the depth given mapped, its filters counted.
countedAt ∷ Int → Effect Counted
countedAt depth = countedFiltersImpl mappedNested
  where
  mappedNested _ = either identity (const "drawn")
    (codeAndCulprit (mapped (nested depth)))

-- | "Birds sing in birds of birds … and cats and cats", the phrases the
-- | depth given; each "and cats" the later conjunct of the noun of a
-- | phrase, the innermost first.
nested ∷ Int → Dependencies
nested depth = sentenceOf
  ( [ word 1 "Birds" "NOUN" 2 "nsubj", word 2 "sing" "VERB" 0 "root" ]
      <> Array.concatMap phraseAt levels
      <> Array.concatMap closingAt levels
  )
  where
  levels = Array.mapWithIndex indexOf (Array.replicate depth unit)
  indexOf index _ = index
  phraseAt level
    | level == 0 = outerPhrase
    | otherwise = innerPhrase level
  closingAt index = closing (depth - 1 - index) (3 + 2 * depth + 2 * index)

-- | "in birds", on "sing".
outerPhrase ∷ Array (Array SyntacticWord)
outerPhrase =
  [ word 3 "in" "ADP" 4 "case", word 4 "birds" "NOUN" 2 "obl" ]

-- | "of birds" at the level given, on the noun of the level above.
innerPhrase ∷ Int → Array (Array SyntacticWord)
innerPhrase level =
  [ word (nounId level - 1) "of" "ADP" (nounId level) "case"
  , word (nounId level) "birds" "NOUN" (nounId (level - 1)) "nmod"
  ]

-- | "and cats", from the ID given, the later conjunct of the level's noun.
closing ∷ Int → Int → Array (Array SyntacticWord)
closing level id =
  [ word id "and" "CCONJ" (id + 1) "cc"
  , word (id + 1) "cats" "NOUN" (nounId level) "conj"
  ]

-- | The ID of the noun of the phrase at the level given.
nounId ∷ Int → Int
nounId level = 4 + 2 * level

-- | How much each count exceeds the one before.
stepsOf ∷ Array Int → Array Int
stepsOf counts = Array.zipWith (-) (Array.drop 1 counts) counts

-- | The first step, none if there is none.
firstOf ∷ Array Int → Int
firstOf steps = Array.foldr const 0 steps
