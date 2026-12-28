-- | The analyses of a coordination of phrases in the object of a phrase
-- | that is itself among coordinated phrases (`Test.CoordinatedNested`;
-- | P2-T04b review rounds 3 and 4, F2): C14's coordination on "hero",
-- | "hero" alone or the first noun of a compound object.
module Test.CoordinatedNestedAnalyses
  ( nested
  , nestedInCompound
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Modifier (PrepPhrase(..))
import Test.Analyses (adjective, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction, coordinatedOf, nominalOf)
import Test.CoordinatedAnalyses (nounsCoordinated, verbsCoordinated)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase, the)

-- | "She came to the hero from a strange land and of a strange parentage
-- | and with gifts."
nested ∷ Analysis
nested = cameWith sentence (prepPhrase "to" hero)
  where
  sentence = "She came to the hero from a strange land and of a strange "
    <> "parentage and with gifts."

-- | "She came to the hero from a strange land and of a strange parentage
-- | and the heroine and with gifts.": "hero" the first noun of a compound
-- | object (review round 4, F2).
nestedInCompound ∷ Analysis
nestedInCompound = cameWith sentence toBoth
  where
  sentence = "She came to the hero from a strange land and of a strange "
    <> "parentage and the heroine and with gifts."
  toBoth = PrepPhrase
    { preposition: { word: "to", modifiers: [] }
    , object: nominalOf
        ( coordinatedOf Nothing hero
            (NonEmptyArray.singleton (conjunction "and" heroine))
        )
        []
    , phraseModifiers: []
    }
  heroine = phrase "heroine" [ the "the" ]

-- | "She came" with the phrase given and "with gifts" coordinated on
-- | "came".
cameWith ∷ String → PrepPhrase → Analysis
cameWith sentence toHero = analysisOf sentence [] clause
  where
  clause = clauseOf (phrase "She" []) (verb "came" []) Nothing
    [ verbsCoordinated (onVerb toHero)
        (NonEmptyArray.singleton (conjunction "and" (onVerb withGifts)))
    ]
  withGifts = prepPhrase "with" (phrase "gifts" [])

-- | "the hero" with C14's coordinated phrases.
hero ∷ NounPhrase
hero = phrase "hero" [ the "the", coordinated ]
  where
  coordinated = nounsCoordinated (onNoun (prepPhrase "from" (strange "land")))
    ( NonEmptyArray.singleton
        (conjunction "and" (onNoun (prepPhrase "of" (strange "parentage"))))
    )

-- | A noun with "a" and "strange".
strange ∷ String → NounPhrase
strange noun = phrase noun [ the "a", adjective "strange" ]
