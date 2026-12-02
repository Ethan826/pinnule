-- | An analysis written out as a JSON v2 document (P2-T01 ruling 1, P2-T02
-- | ruling 1, P2-T03 ruling 1), so that generated analyses reach layout
-- | through the decoder as an author's would (review round 1, F5). Every
-- | adjective, adverb and preposition is written as a word object with
-- | its list of modifiers, which the format reads the same as the string
-- | when the list is empty; a test that decodes the text back to the
-- | analysis it came from checks this writer as well. Strings escape only
-- | the quotation mark and the backslash, which is all the generated words
-- | and sentences need; no control character is written.
module Test.AnalysisEncoding (encodedAnalysis) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Data.String (Pattern(..), Replacement(..), joinWith, replaceAll)
import Domain.Grammar (Analysis, NounPhrase, Sentence(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier(..)
  , PrepPhrase(..)
  )
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier

-- | The analysis as a format 2 document.
encodedAnalysis ∷ Analysis → String
encodedAnalysis analysis = object
  [ field "format" "2"
  , field "sentence" (quoted analysis.sentence)
  , field "alternatives"
      (list (map sentence (NonEmptyArray.toArray analysis.alternatives)))
  ]

sentence ∷ Sentence → String
sentence (SimpleSentence clause) = object
  [ field "subject" (nounPhrase clause.subject)
  , field "predicate" predicate
  ]
  where
  verb = clause.predicate.verb
  predicate = object
    [ field "verb" (verbObject verb.words verb.modifiers)
    , field "directObject" (maybe "null" nounPhrase directObject)
    ]
  directObject = clause.predicate.directObject
  verbObject words modifiers = object
    [ field "words" (list (map quoted (NonEmptyArray.toArray words)))
    , field "modifiers" (list (map verbModifier modifiers))
    ]

nounPhrase ∷ NounPhrase → String
nounPhrase phrase = object
  [ field "head" (headOf phrase.head)
  , field "modifiers" (list (map nounModifier phrase.modifiers))
  ]

headOf ∷ Head → String
headOf head = case head of
  Noun word → categorized "noun" (quoted word)
  Pronoun word → categorized "pronoun" (quoted word)

nounModifier ∷ NounModifier → String
nounModifier modifier = case modifier of
  Article word → categorized "article" (quoted word)
  Adjective (AdjectivePhrase adjective) →
    categorized "adjective" (wordObject adjective.word adjective.modifiers)
  AttributiveNoun word → categorized "noun" (quoted word)
  Prepositional phrase → categorized "phrase" (prepPhrase phrase)

verbModifier ∷ VerbModifier → String
verbModifier modifier = case modifier of
  VerbModifier.Adverb adverb → adverbOf adverb
  VerbModifier.Prepositional phrase → categorized "phrase" (prepPhrase phrase)

adverbOf ∷ AdverbPhrase → String
adverbOf (AdverbPhrase adverb) =
  categorized "adverb" (wordObject adverb.word adverb.modifiers)

prepPhrase ∷ PrepPhrase → String
prepPhrase (PrepPhrase phrase) = object
  [ field "preposition"
      (wordObject phrase.preposition.word phrase.preposition.modifiers)
  , field "object" (nounPhrase phrase.object)
  , field "modifiers" (list (map adverbOf phrase.phraseModifiers))
  ]

-- | A word with its adverbs.
wordObject ∷ String → Array AdverbPhrase → String
wordObject word modifiers = object
  [ field "word" (quoted word)
  , field "modifiers" (list (map adverbOf modifiers))
  ]

-- | An object whose one key is the category.
categorized ∷ String → String → String
categorized category value = object [ field category value ]

object ∷ Array String → String
object fields = "{" <> joinWith "," fields <> "}"

list ∷ Array String → String
list items = "[" <> joinWith "," items <> "]"

field ∷ String → String → String
field key value = quoted key <> ":" <> value

quoted ∷ String → String
quoted text = "\"" <> escaped <> "\""
  where
  escaped = replaceAll (Pattern "\"") (Replacement "\\\"")
    (replaceAll (Pattern "\\") (Replacement "\\\\") text)
