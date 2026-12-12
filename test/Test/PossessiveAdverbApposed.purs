-- | Clauses and documents with a relative word in or around an
-- | appositive, for `Test.PossessiveAdverbPrecedence` (P3-T02c ruling 3;
-- | correction 4, F2): "Rex, dog, called", built in code outside the
-- | smart constructor, and the same as JSON, to stand as a relative
-- | clause (`Test.PossessiveAdverbJson.inClause`) or as the sentence's
-- | own clause (`outside`).
module Test.PossessiveAdverbApposed
  ( joinedWith
  , apposed
  , rexWith
  , apposedTo
  , joinedItem
  , whoseJson
  , joinedJson
  , possessiveWhoseJson
  , possessiveHead
  , possessiveOf
  , joinedPossessive
  , joinedPossessiveJson
  , joinedPossessiveItem
  , ofWhoJson
  , appositiveJson
  , joinedAround
  , outside
  , outsidePath
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Clause, Nominal)
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( Appositive(..)
  , NounModifier(..)
  , plainAdjective
  , singleNominal
  )
import Domain.Grammar.Possessive as Possession
import Test.RelativeBuilders
  ( clauseOf
  , nounPhrase
  , nounPhraseOn
  , partOf
  , single
  )

-- | The item given and "old", coordinated.
joinedWith ∷ NounModifier → NounModifier
joinedWith first = Coordinate
  { first
  , rest: NonEmptyArray.singleton
      { joiner: Conjunction "and", item: Adjective (plainAdjective "old") }
  , correlative: Nothing
  }

-- | A simple appositive "dog" with the modifiers given.
apposed ∷ Array NounModifier → Maybe Appositive
apposed modifiers = Just (SimpleAppositive { head: Noun "dog", modifiers })

-- | "Rex, …, called", the modifiers and the appositive given on its
-- | subject.
rexWith ∷ Array NounModifier → Maybe Appositive → Clause
rexWith modifiers appositive = clauseOf
  (apposedTo (Noun "Rex") modifiers appositive)
  (partOf [ "called" ] [] Nothing Nothing)

-- | A possessive whose head is the relative word given.
possessiveOf ∷ String → NounModifier
possessiveOf word = Possessive
  (Possession.Possessive { head: Relative word, modifiers: [] })

-- | "whose" at a possessive's head on "cat", the object of a phrase that
-- | is the first item of joined modifiers (correction 5, F2).
joinedPossessive ∷ NounModifier
joinedPossessive = joinedWith
  (nounPhraseOn "of" (single (Noun "cat") [ possessiveOf "whose" ]))

-- | The noun phrase with the appositive given.
apposedTo ∷ Head → Array NounModifier → Maybe Appositive → Nominal
apposedTo head modifiers appositive =
  singleNominal ((nounPhrase head modifiers) { appositive = appositive })

-- | The key of "whose" as the first item of the first modifier,
-- | coordinated.
joinedItem ∷ String
joinedItem = ".modifiers[0].coordinated.conjuncts[0].relative"

whoseJson ∷ String
whoseJson = """{"relative":"whose"}"""

joinedJson ∷ String
joinedJson =
  """{"coordinated":{"conjuncts":[{"relative":"whose"},
  {"adjective":"old"}],"joiners":[{"conjunction":"and"}]}}"""

-- | "whose" written as a possessive's head.
possessiveWhoseJson ∷ String
possessiveWhoseJson = """{"possessive":{"head":{"relative":"whose"}}}"""

-- | A phrase "of cat", "whose" written as the head of a possessive on
-- | "cat", the first item of joined modifiers (correction 5, F2).
joinedPossessiveJson ∷ String
joinedPossessiveJson =
  """{"coordinated":{"conjuncts":[{"phrase":{"preposition":"of",
  "object":{"head":{"noun":"cat"},"modifiers":["""
    <> possessiveWhoseJson
    <> """]}}},{"adjective":"old"}],"joiners":[{"conjunction":"and"}]}}"""

-- | The key of "whose" at the head of a possessive, the first modifier.
possessiveHead ∷ String
possessiveHead = ".modifiers[0].possessive.head.relative"

-- | The key of "whose" at the possessive's head in
-- | `joinedPossessiveJson`.
joinedPossessiveItem ∷ String
joinedPossessiveItem = ".modifiers[0].coordinated.conjuncts[0].phrase.object"
  <> ".modifiers[0].possessive.head.relative"

ofWhoJson ∷ String
ofWhoJson =
  """{"phrase":{"preposition":"of","object":{"head":
  {"relative":"who"}}}}"""

-- | "Rex, dog, called" as a clause, the modifier given on the appositive.
appositiveJson ∷ String → String
appositiveJson modifier =
  """{"subject":{"head":{"noun":"Rex"},"appositive":{"head":{"noun":
  "dog"},"modifiers":[""" <> modifier
    <> """]}},"predicate":{"verb":{"words":["called"]}}}"""

-- | "Rex called", its subject under joined phrases, the first of which
-- | holds, on its object, an appositive with "whose".
joinedAround ∷ String
joinedAround =
  """{"subject":{"head":{"noun":"Rex"},"modifiers":[{"coordinated":
  {"conjuncts":[{"phrase":{"preposition":"of","object":{"head":{"noun":
  "cat"},"appositive":{"head":{"noun":"dog"},"modifiers":[{"relative":
  "whose"}]}}}},{"adjective":"old"}],"joiners":[{"conjunction":"and"}]}}]},
  "predicate":{"verb":{"words":["called"]}}}"""

-- | The clause given as the sentence's own.
outside ∷ String → String
outside clauseJson =
  """{"format":2,"sentence":"Rex dog whose called.","alternatives":["""
    <> clauseJson
    <> "]}"

-- | Where the appositive stands in the sentence's own clause.
outsidePath ∷ String
outsidePath = "alternatives[0].subject.appositive"
