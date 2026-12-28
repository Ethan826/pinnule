-- | Coordinated phrases nested in one another (P2-T04b review round 5,
-- | F3, owner ruling 4 of the continuation): "I sat for apples and by
-- | me.", the same coordination nested under "apples", to the depth given.
-- | `applesNested` draws it three levels deep through validation, notation
-- | and the public layout entry point, with the fixed metric at the
-- | reference settings (`Test.Features.LayoutPhraseTiming` counts the
-- | words it measures in a child process). It is a function of the
-- | counting function its metric's advance runs on every word measured
-- | (`Test.Counted`), so that the child process, not the import, does the
-- | work; it gives "drawn", or why it could not draw.
module Test.CoordinatedTimingCases
  ( nestingLevels
  , applesTo
  , applesNested
  , applesNestedAtProductionSize
  , applesDrawn
  , applesJoinedDrawn
  , analysisDrawn
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Foldable (traverse_)
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Variant (Variant)
import Domain.Geometry (Units, fromInt)
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Modifier (NounModifier, PrepPhrase)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Style
  ( Style
  , StyleErrors
  , mkStyle
  , referenceFontSize
  , settingsAt
  )
import Features.Notation (diagrams)
import Test.Analyses (analysisOf, clauseOf, phrase, validated, verb)
import Test.Compounds (conjunction)
import Test.Counted (countingWith)
import Test.CoordinatedAnalyses (nounsCoordinated, verbsCoordinated)
import Test.LayoutFixtures (laidOut)
import Test.Metrics (fixedMetricsAt, referenceMetrics)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)

type Refusal = Variant (StyleErrors ())

-- | How many coordinations deep the timed case nests.
nestingLevels ∷ Int
nestingLevels = 3

-- | "I sat for apples and by me.", nested three levels, drawn, each word
-- | measured counted.
applesNested ∷ (String → String) → String
applesNested count =
  applesDrawn (countingWith count referenceMetrics) nestingLevels

-- | The same case measured and laid out at production precision (G2b).
applesNestedAtProductionSize ∷ (String → String) → String
applesNestedAtProductionSize count = applesAt referenceFontSize metrics
  nestingLevels
  where
  metrics = countingWith count (fixedMetricsAt referenceFontSize)

-- | "I sat for apples and by me.", nested the levels given, drawn with
-- | the metric given at the reference settings: "drawn", or why not.
applesDrawn ∷ TextMetrics → Int → String
applesDrawn metrics levels = drawnAt (fromInt 1600) metrics (applesTo levels)

applesAt ∷ Units → TextMetrics → Int → String
applesAt fontSize metrics levels = drawnAt fontSize metrics (applesTo levels)

-- | The analysis drawn with the metric given at the reference settings:
-- | "drawn", or why not.
analysisDrawn ∷ TextMetrics → Analysis → String
analysisDrawn = drawnAt (fromInt 1600)

drawnAt ∷ Units → TextMetrics → Analysis → String
drawnAt fontSize metrics analysis = either identity (const "drawn") do
  style ← lmap show styled
  valid ← lmap show (validated analysis)
  traverse_ (laidOut style) (NonEmptyArray.toArray (diagrams valid))
  where
  styled ∷ Either Refusal Style
  styled = mkStyle metrics (settingsAt fontSize)

-- | "I sat for apples and by me.", the coordination on "sat", and on each
-- | "apples" but the deepest the same coordination again, the levels given
-- | in all.
applesTo ∷ Int → Analysis
applesTo = applesJoinedTo "and"

-- | "I sat for apples <joiner> by me.", nested the levels given, drawn
-- | with the metric given at the reference settings: "drawn", or why not.
applesJoinedDrawn ∷ TextMetrics → String → Int → String
applesJoinedDrawn metrics joiner levels =
  drawnAt (fromInt 1600) metrics (applesJoinedTo joiner levels)

-- | `applesTo` with every conjunction the one given.
applesJoinedTo ∷ String → Int → Analysis
applesJoinedTo joiner levels = analysisOf sentence [] clause
  where
  clause = clauseOf (phrase "I" []) (verb "sat" []) Nothing
    [ verbsCoordinated (onVerb (prepPhrase "for" (applesBelow nesting 1)))
        (NonEmptyArray.singleton (conjunction joiner (onVerb byMe)))
    ]
  nesting = { joiner, levels }
  sentence = joinWith " " (opening <> closing) <> "."
  opening = [ "I", "sat" ] <> repeated [ "for", "apples" ]
  closing = repeated [ joiner, "by", "me" ]
  repeated words = Array.concat (Array.replicate levels words)

-- | The conjunction of every level, and how many levels there are.
type Nesting = { joiner ∷ String, levels ∷ Int }

-- | "apples" at the level given, holding the next level's coordination
-- | unless it is the deepest.
applesBelow ∷ Nesting → Int → NounPhrase
applesBelow nesting level
  | level >= nesting.levels = phrase "apples" []
  | otherwise = applesHolding (nestedBelow nesting level)

-- | "apples" holding the coordination given.
applesHolding ∷ NounModifier → NounPhrase
applesHolding coordination = phrase "apples" [ coordination ]

-- | The coordination on "apples" at the level given.
nestedBelow ∷ Nesting → Int → NounModifier
nestedBelow nesting level = nounsCoordinated
  (onNoun (prepPhrase "for" (applesBelow nesting (level + 1))))
  (NonEmptyArray.singleton (conjunction nesting.joiner (onNoun byMe)))

byMe ∷ PrepPhrase
byMe = prepPhrase "by" (phrase "me" [])
