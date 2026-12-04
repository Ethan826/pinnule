-- | Coordinated modifiers built by hand (P2-T04b): builders, and the
-- | reference analyses of the Phase 2 corpus rows C12 to C15
-- | (`docs/corpus/phase-2.md`), as the scans read them (ruling 5).
module Test.CoordinatedAnalyses
  ( nounsCoordinated
  , verbsCoordinated
  , mentalMoralMuscular
  , deliberatelyAndPresumptuously
  , heroOfTheBook
  , sortOfGunpowder
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Coordination (Joiner)
import Domain.Grammar.Modifier (NounModifier)
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Analyses (adjective, adverb, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction, understood)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase, the)

-- | A noun's modifiers coordinated, no correlative.
nounsCoordinated
  ∷ NounModifier
  → NonEmptyArray { joiner ∷ Joiner, item ∷ NounModifier }
  → NounModifier
nounsCoordinated first rest =
  Modifier.Coordinate { first, rest, correlative: Nothing }

-- | A verb's modifiers coordinated, no correlative.
verbsCoordinated
  ∷ VerbModifier
  → NonEmptyArray { joiner ∷ Joiner, item ∷ VerbModifier }
  → VerbModifier
verbsCoordinated first rest =
  VerbModifier.Coordinate { first, rest, correlative: Nothing }

-- | C12, HL 20.3: "The" an ordinary modifier of "powers"; "mental",
-- | "moral" and "muscular" coordinated, an understood joiner and "and".
mentalMoralMuscular ∷ Analysis
mentalMoralMuscular = analysisOf sentence [] clause
  where
  sentence = "The mental, moral, and muscular powers are improved by use."
  clause = clauseOf powers (verb "are" [ "improved" ]) Nothing [ byUse ]
  powers = phrase "powers" [ the "The", coordinated ]
  byUse = onVerb (prepPhrase "by" (phrase "use" []))
  coordinated = nounsCoordinated (adjective "mental") gaps
  gaps = NonEmptyArray.cons' (understood "and" (adjective "moral"))
    [ conjunction "and" (adjective "muscular") ]

-- | C13, HL 20.13: "Some" on "men"; two adverbs coordinated on "sin".
deliberatelyAndPresumptuously ∷ Analysis
deliberatelyAndPresumptuously = analysisOf sentence [] clause
  where
  sentence = "Some men sin deliberately and presumptuously."
  clause = clauseOf men (verb "sin" []) Nothing [ coordinated ]
  men = phrase "men" [ adjective "Some" ]
  coordinated = verbsCoordinated (adverb "deliberately") gaps
  gaps = NonEmptyArray.singleton
    (conjunction "and" (adverb "presumptuously"))

-- | C14, HL 20.4: "of the Book of Job" on "hero", "of Job" nested; two
-- | phrases coordinated on "came".
heroOfTheBook ∷ Analysis
heroOfTheBook = analysisOf sentence [] clause
  where
  sentence = "The hero of the Book of Job came from a strange land and of "
    <> "a strange parentage."
  clause = clauseOf hero (verb "came" []) Nothing [ coordinated ]
  hero = phrase "hero" [ the "The", onNoun ofTheBook ]
  ofTheBook = prepPhrase "of" (phrase "Book" [ the "the", onNoun ofJob ])
  ofJob = prepPhrase "of" (phrase "Job" [])
  coordinated = verbsCoordinated (onVerb fromLand) gaps
  fromLand = prepPhrase "from" (strange "land")
  ofParentage = prepPhrase "of" (strange "parentage")
  gaps = NonEmptyArray.singleton (conjunction "and" (onVerb ofParentage))

-- | C15, HL 20.12: "of gunpowder" on "sort"; "at an early period" and the
-- | coordinated "in China" and "in other parts of Asia" on "was used",
-- | "of Asia" nested under "parts".
sortOfGunpowder ∷ Analysis
sortOfGunpowder = analysisOf sentence [] clause
  where
  sentence = "A sort of gunpowder was used at an early period in China and "
    <> "in other parts of Asia."
  clause = clauseOf sort (verb "was" [ "used" ]) Nothing
    [ onVerb atPeriod, coordinated ]
  sort = phrase "sort" [ the "A", onNoun ofGunpowder ]
  ofGunpowder = prepPhrase "of" (phrase "gunpowder" [])
  atPeriod = prepPhrase "at" (phrase "period" [ the "an", earlyWord ])
  earlyWord = adjective "early"
  coordinated = verbsCoordinated (onVerb inChina) gaps
  inChina = prepPhrase "in" (phrase "China" [])
  gaps = NonEmptyArray.singleton (conjunction "and" (onVerb inParts))
  inParts = prepPhrase "in" otherParts
  otherParts = phrase "parts" [ adjective "other", onNoun ofAsia ]
  ofAsia = prepPhrase "of" (phrase "Asia" [])

-- | A noun with "a" and "strange", as both of C14's objects have.
strange ∷ String → NounPhrase
strange noun = phrase noun [ the "a", adjective "strange" ]
