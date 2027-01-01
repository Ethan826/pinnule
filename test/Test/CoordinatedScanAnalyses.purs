-- | The analyses the coordinated depth scan is checked on
-- | (`Test.Features.LayoutCoordinatedScan`): the reviewers' two sentences
-- | (P2-T04b review rounds 2 and 3), and small cases, phrases of one- and
-- | two-letter words, whose scans run past one band period but are short
-- | enough to compare with the slow exact scan, every conjunct hung
-- | afresh at every step (owner ruling R2, review round 4).
module Test.CoordinatedScanAnalyses
  ( corridor
  , wandered
  , smallCases
  , pastPeriodCases
  , joinedPhrases
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Domain.Grammar (Analysis)
import Domain.Grammar.Modifier as Modifier
import Test.Analyses
  ( adjective
  , adverbPhrase
  , analysisOf
  , clauseOf
  , phrase
  , verb
  )
import Test.Compounds (conjunction)
import Test.CoordinatedAnalyses (verbsCoordinated)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase, prepPhraseWith)

-- | The reviewer's sentence for round 2, F1.
corridor ∷ Analysis
corridor = analysisOf sentence [] clause
  where
  sentence =
    "She spoke in unreasonable awe and through a corridor opposite "
      <> "industrial machinery."
  clause = clauseOf (phrase "She" []) (verb "spoke" []) Nothing
    [ verbsCoordinated (onVerb inAwe)
        (NonEmptyArray.singleton (conjunction "and" (onVerb through)))
    ]
  inAwe = prepPhrase "in" (phrase "awe" [ adjective "unreasonable" ])
  through = prepPhrase "through" (phrase "corridor" [ a, opposite ])
  a = Modifier.Article "a"
  opposite = onNoun
    (prepPhrase "opposite" (phrase "machinery" [ adjective "industrial" ]))

-- | The reviewer's sentence for round 2, F2.
wandered ∷ Analysis
wandered = analysisOf sentence [] clause
  where
  sentence = "She wandered in awe or just through town."
  clause = clauseOf (phrase "She" []) (verb "wandered" []) Nothing
    [ verbsCoordinated (onVerb (prepPhrase "in" (phrase "awe" [])))
        (NonEmptyArray.singleton (conjunction "or" (onVerb justThrough)))
    ]
  justThrough = prepPhraseWith words (phrase "town" [])
  words =
    { preposition: "through"
    , ofPreposition: [ adverbPhrase "just" [] ]
    , ofPhrase: []
    }

-- | Two phrases coordinated on "sat", the second with a longer preposition:
-- | the first's object, long enough to reach past the second's slant,
-- | must pass below the second phrase, and its preposition is long enough
-- | that its own step lies a short way above where it clears.
-- | The four-letter first prepositions start their own step lower than
-- | the three-letter ones, so their second preposition is longer, that
-- | their scans still run past a band period now that the last phrase
-- | hangs from the line itself (G4b). These are the slow tier's brute
-- | force's inputs (`Test.Features.LayoutCoordinatedOracles`), as before
-- | G4e.
smallCases ∷ Array Analysis
smallCases =
  [ twoPhrases "for" "apples" "beside" "me"
  , twoPhrases "off" "apples" "around" "us"
  , twoPhrases "into" "apples" "alongside" "me"
  , twoPhrases "upon" "apples" "underneath" "us"
  ]

-- | The small cases whose first phrase is still lowered, and whose scans
-- | still run past a band period, since G4e: with "apples" the
-- | four-letter ones now hang at their own step, a wider gap costing less
-- | than the fall it saves (`Features.Layout.CoordinationTrade`), so
-- | their first object is "pineapples" here.
pastPeriodCases ∷ Array Analysis
pastPeriodCases =
  [ twoPhrases "for" "apples" "beside" "me"
  , twoPhrases "off" "apples" "around" "us"
  , twoPhrases "into" "pineapples" "alongside" "me"
  , twoPhrases "upon" "pineapples" "underneath" "us"
  ]

-- | "I sat" with the two phrases given, "and" between them.
twoPhrases ∷ String → String → String → String → Analysis
twoPhrases = joinedPhrases "and"

-- | "I sat" with the two phrases given, the joiner given between them.
joinedPhrases ∷ String → String → String → String → String → Analysis
joinedPhrases joiner first firstObject second secondObject =
  analysisOf sentence [] clause
  where
  sentence =
    joinWith " "
      [ "I sat", first, firstObject, joiner, second, secondObject ]
      <> "."
  clause = clauseOf (phrase "I" []) (verb "sat" []) Nothing
    [ verbsCoordinated (onVerb (prepPhrase first (phrase firstObject [])))
        ( NonEmptyArray.singleton
            (conjunction joiner (onVerb (prepPhrase second object)))
        )
    ]
  object = phrase secondObject []
