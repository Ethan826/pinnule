-- | Coordinated modifiers in JSON v2 (P2-T04b ruling 1): a noun's or a
-- | verb's modifier may be `{ "coordinated": { "conjuncts": [...],
-- | "joiners": [...] } }`, two conjuncts or more and one joiner per gap. A
-- | noun's conjuncts are adjectives, attributive nouns or phrases, a
-- | verb's adverbs or phrases; an article, a coordination inside a
-- | conjunct and a correlative are each refused at its path, and the
-- | counts with them, so a document wrong in several places names every
-- | place.
module Test.Format.AnalysisCoordinatedModifiers
  ( analysisCoordinatedModifiersSpec
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Domain.Grammar (Analysis)
import Domain.Grammar.Modifier (NounModifier)
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier)
import Test.Analyses (adjective, adverb, analysisOf, clauseOf, phrase, verb)
import Test.CompoundJson (documentOf, nounJson)
import Test.Compounds (conjunction, understood)
import Test.CoordinatedAnalyses (nounsCoordinated, verbsCoordinated)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisCoordinatedModifiersSpec ∷ Spec Unit
analysisCoordinatedModifiersSpec =
  describe "Format.Analysis, coordinated modifiers" do
    it "reads a noun's adjectives, nouns and phrases, mixed"
      (deferred readsNoun)
    it "reads a verb's adverbs and phrases, mixed" (deferred readsVerb)
    it "names every failure of a coordination, each at its path, together"
      (deferred namesEveryFailure)
    it "refuses an article in a verb's coordination at its path"
      (deferred refusesArticle)
    it "reports a surplus joiner beside no conjuncts and a correlative"
      (deferred reportsSurplusJoiner)
    it "reads an empty coordination, refusing its missing fields"
      (deferred readsEmpty)
  where
  readsNoun _ =
    decodedAnalysis (documentOf mixedNoun (verbJson []))
      `shouldEqual` Right (testedWith mixedNounRead [])
  readsVerb _ =
    decodedAnalysis (onVerbOnly [ mixedVerb ])
      `shouldEqual` Right (testedWith [] [ mixedVerbRead ])
  namesEveryFailure _ =
    decodedAnalysis (documentOf badNoun (verbJson [ oneConjunct ]))
      `shouldEqual` refused
        { path: nounCoordination <> ".conjuncts[0].article"
        , expected: "no article: an article cannot be coordinated"
        , found: "\"The\""
        }
        [ { path: nounCoordination <> ".conjuncts[1].coordinated"
          , expected:
              "no coordination: a coordination cannot hold a coordination"
          , found: "an object"
          }
        , { path: nounCoordination <> ".conjuncts[2]"
          , expected: "one key: \"adjective\", \"noun\" or \"phrase\""
          , found: "the key \"adverb\""
          }
        , { path: nounCoordination <> ".joiners"
          , expected: "2 joiners, one per gap"
          , found: "1 joiner"
          }
        , { path: nounCoordination <> ".correlative"
          , expected:
              "no correlative: a correlative on modifiers is not drawn yet"
          , found: "\"both\""
          }
        , { path: verbCoordination <> ".conjuncts"
          , expected: "two conjuncts or more"
          , found: "1 conjunct"
          }
        ]
  refusesArticle _ =
    decodedAnalysis (onVerbOnly [ articleOnVerb ])
      `shouldEqual` refused
        { path: verbCoordination <> ".conjuncts[0].article"
        , expected: "no article: an article cannot be coordinated"
        , found: "\"The\""
        }
        []
  reportsSurplusJoiner _ =
    decodedAnalysis (onVerbOnly [ noConjuncts ])
      `shouldEqual` refused
        { path: verbCoordination <> ".conjuncts"
        , expected: "two conjuncts or more"
        , found: "0 conjuncts"
        }
        [ { path: verbCoordination <> ".joiners"
          , expected: "0 joiners, one per gap"
          , found: "1 joiner"
          }
        , { path: verbCoordination <> ".correlative"
          , expected:
              "no correlative: a correlative on modifiers is not drawn yet"
          , found: "\"both\""
          }
        ]
  readsEmpty _ =
    decodedAnalysis (onVerbOnly [ empty ])
      `shouldEqual` refused
        { path: verbCoordination <> ".conjuncts"
        , expected: "an array"
        , found: "nothing"
        }
        [ { path: verbCoordination <> ".joiners"
          , expected: "an array"
          , found: "nothing"
          }
        ]
  nounCoordination = "alternatives[0].subject.modifiers[0].coordinated"
  verbCoordination = "alternatives[0].predicate.verb.modifiers[0].coordinated"
  empty = "{ \"coordinated\": {} }"

-- | "Compounds are tested.", with the subject's and the verb's modifiers.
testedWith ∷ Array NounModifier → Array VerbModifier → Analysis
testedWith nounModifiers verbModifiers = analysisOf sentence [] clause
  where
  sentence = "Compounds are tested."
  clause = clauseOf compounds (verb "are" [ "tested" ]) Nothing
    verbModifiers
  compounds = phrase "Compounds" nounModifiers

-- | The document with a plain subject and the verb's modifiers' JSON.
onVerbOnly ∷ Array String → String
onVerbOnly modifiers = documentOf (nounJson "Compounds") (verbJson modifiers)

-- | The predicate "are tested" with the modifiers' JSON text.
verbJson ∷ Array String → String
verbJson modifiers = """{ "verb": { "words": [ "are", "tested" ], """
  <> """"modifiers": [ """
  <> joinWith ", " modifiers
  <> " ] } }"

-- | An adjective, an attributive noun and a phrase coordinated on
-- | "Compounds", an understood joiner and "and".
mixedNoun ∷ String
mixedNoun = """{ "head": { "noun": "Compounds" }, "modifiers": [ """
  <> """{ "coordinated": { "conjuncts": [ { "adjective": "small" }, """
  <> """{ "noun": "paper" }, { "phrase": { "preposition": "of", """
  <> """"object": { "head": { "noun": "note" } } } } ], """
  <> """"joiners": [ { "understood": "and" }, """
  <> """{ "conjunction": "and" } ] } } ] }"""

mixedNounRead ∷ Array NounModifier
mixedNounRead = [ nounsCoordinated (adjective "small") gaps ]
  where
  gaps = NonEmptyArray.cons' (understood "and" paper)
    [ conjunction "and" (onNoun ofNote) ]
  paper = Modifier.AttributiveNoun "paper"
  ofNote = prepPhrase "of" (phrase "note" [])

-- | An adverb and a phrase coordinated on the verb.
mixedVerb ∷ String
mixedVerb = """{ "coordinated": { "conjuncts": [ { "adverb": "often" }, """
  <> """{ "phrase": { "preposition": "by", "object": """
  <> """{ "head": { "noun": "hand" } } } } ], """
  <> """"joiners": [ { "conjunction": "or" } ] } }"""

mixedVerbRead ∷ VerbModifier
mixedVerbRead = verbsCoordinated (adverb "often") gaps
  where
  gaps = NonEmptyArray.singleton (conjunction "or" (onVerb byHand))
  byHand = prepPhrase "by" (phrase "hand" [])

-- | A noun's coordination of an article, a coordination and an adverb,
-- | one joiner short, with a correlative.
badNoun ∷ String
badNoun = """{ "head": { "noun": "Compounds" }, "modifiers": [ """
  <> """{ "coordinated": { "conjuncts": [ { "article": "The" }, """
  <> """{ "coordinated": { "conjuncts": [], "joiners": [] } }, """
  <> """{ "adverb": "far" } ], """
  <> """"joiners": [ { "conjunction": "and" } ], """
  <> """"correlative": "both" } } ] }"""

-- | A verb's coordination of an article and an adverb (review round 2,
-- | F4).
articleOnVerb ∷ String
articleOnVerb = """{ "coordinated": { "conjuncts": [ { "article": "The" }, """
  <> """{ "adverb": "far" } ], "joiners": [ { "conjunction": "and" } ] } }"""

-- | A verb's coordination of no conjuncts, one joiner and a correlative
-- | (review round 2, F5).
noConjuncts ∷ String
noConjuncts = """{ "coordinated": { "conjuncts": [], """
  <> """"joiners": [ { "conjunction": "and" } ], "correlative": "both" } }"""

-- | A verb's coordination of one adverb and no joiner.
oneConjunct ∷ String
oneConjunct = """{ "coordinated": { "conjuncts": [ { "adverb": "far" } ], """
  <> """"joiners": [] } }"""
