-- | The reference analyses of corpus rows C11, C16 to C19 and S01 to S04
-- | (`docs/corpus/phase-2.md`), built by hand (P2-T04).
module Test.CompoundAnalyses
  ( bothFriendAndFoe
  , formsAndKinds
  , jamesAndJohn
  , moonRevolves
  , everyStalk
  , anxiousWives
  , cottonGrows
  , onSundays
  , jamesStudies
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, Predicate, Sentence(..), Verb)
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (Nominal)
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier)
import Test.Analyses (adjective, analysisOf, phrase)
import Test.Compounds
  ( conjunction
  , coordinatedOf
  , nominalOf
  , partOf
  , predicateOf
  , single
  , understood
  )
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)

-- | C11, HL 20.16: a correlative on a compound subject.
bothFriendAndFoe ∷ Analysis
bothFriendAndFoe = analysisOf "Both friend and foe applauded." []
  ( SimpleSentence
      { subject: nominalOf
          ( coordinatedOf (Just "Both") (phrase "friend" [])
              (NonEmptyArray.singleton (conjunction "and" (phrase "foe" [])))
          )
          []
      , predicate: onePart (verbOf "applauded" []) Nothing
      }
  )

-- | C16, HL 20.7: each conjunct with its own modifiers and phrase.
formsAndKinds ∷ Analysis
formsAndKinds = analysisOf
  ( "All forms of the lever and all the principal kinds of hinges are "
      <> "found in the body."
  )
  []
  ( SimpleSentence
      { subject: nominalOf
          ( coordinatedOf Nothing forms
              (NonEmptyArray.singleton (conjunction "and" kinds))
          )
          []
      , predicate: onePart
          { words: NonEmptyArray.cons' "are" [ "found" ]
          , modifiers:
              [ onVerb (prepPhrase "in" (phrase "body" [ the "the" ])) ]
          }
          Nothing
      }
  )
  where
  forms = phrase "forms"
    [ adjective "All"
    , onNoun (prepPhrase "of" (phrase "lever" [ the "the" ]))
    ]
  kinds = phrase "kinds"
    [ adjective "all"
    , the "the"
    , adjective "principal"
    , onNoun (prepPhrase "of" (phrase "hinges" []))
    ]

-- | C17, HL 28.15: compound subject, predicate and shared object.
jamesAndJohn ∷ Analysis
jamesAndJohn = analysisOf
  "James and John study and recite grammar and arithmetic."
  []
  ( SimpleSentence
      { subject: pair "James" "John"
      , predicate: predicateOf
          ( coordinatedOf Nothing (partOf (verbOf "study" []) Nothing)
              ( NonEmptyArray.singleton
                  (conjunction "and" (partOf (verbOf "recite" []) Nothing))
              )
          )
          (Just (pair "grammar" "arithmetic"))
          []
      }
  )

-- | C18, HL 28.9: one part with its own object and phrase.
moonRevolves ∷ Analysis
moonRevolves = analysisOf
  "The moon revolves, and keeps the same side toward us."
  []
  ( SimpleSentence
      { subject: single (phrase "moon" [ the "The" ])
      , predicate: predicateOf
          ( coordinatedOf Nothing (partOf (verbOf "revolves" []) Nothing)
              (NonEmptyArray.singleton (conjunction "and" keeps))
          )
          Nothing
          []
      }
  )
  where
  keeps = partOf (verbOf "keeps" [ onVerb (prepPhrase "toward" us) ])
    (Just (single (phrase "side" [ the "the", adjective "same" ])))
  us = { head: Head.Pronoun "us", modifiers: [], appositive: Nothing }

-- | C19, HL 28.12: a shared modifier on a compound subject, and a
-- | compound object with understood joiners and a shared phrase.
everyStalk ∷ Analysis
everyStalk = analysisOf
  ( "Every stalk, bud, flower, and seed displays a figure, a proportion, "
      <> "a harmony, beyond the reach of art."
  )
  []
  ( SimpleSentence
      { subject: nominalOf
          ( coordinatedOf Nothing (phrase "stalk" [])
              ( NonEmptyArray.cons' (understood "and" (phrase "bud" []))
                  [ understood "and" (phrase "flower" [])
                  , conjunction "and" (phrase "seed" [])
                  ]
              )
          )
          [ adjective "Every" ]
      , predicate: onePart (verbOf "displays" []) (Just objects)
      }
  )
  where
  objects = nominalOf
    ( coordinatedOf Nothing (withA "figure")
        ( NonEmptyArray.cons' (understood "and" (withA "proportion"))
            [ understood "and" (withA "harmony") ]
        )
    )
    [ onNoun (prepPhrase "beyond" reach) ]
  withA head = phrase head [ the "a" ]
  reach = phrase "reach"
    [ the "the", onNoun (prepPhrase "of" (phrase "art" [])) ]

-- | S01, after HL 20.1: a shared modifier and an understood joiner.
anxiousWives ∷ Analysis
anxiousWives = analysisOf
  "Anxious wives, sisters, and mothers wait for the news."
  []
  ( SimpleSentence
      { subject: nominalOf
          ( coordinatedOf Nothing (phrase "wives" [])
              ( NonEmptyArray.cons' (understood "and" (phrase "sisters" []))
                  [ conjunction "and" (phrase "mothers" []) ]
              )
          )
          [ adjective "Anxious" ]
      , predicate: onePart
          (verbOf "wait" [ onVerb (prepPhrase "for" theNews) ])
          Nothing
      }
  )
  where
  theNews = phrase "news" [ the "the" ]

-- | S02, after GL Lesson 46: a compound object of a preposition.
cottonGrows ∷ Analysis
cottonGrows = analysisOf "Cotton grows in Egypt, India, and the United States."
  []
  ( SimpleSentence
      { subject: single (phrase "Cotton" [])
      , predicate: onePart (verbOf "grows" [ onVerb inPlaces ]) Nothing
      }
  )
  where
  inPlaces = Modifier.PrepPhrase
    { preposition: { word: "in", modifiers: [] }
    , object: places
    , phraseModifiers: []
    }
  places = nominalOf
    ( coordinatedOf Nothing (phrase "Egypt" [])
        ( NonEmptyArray.cons' (understood "and" (phrase "India" []))
            [ conjunction "and" theStates ]
        )
    )
    []
  theStates = phrase "States" [ the "the", Modifier.AttributiveNoun "United" ]

-- | S03: a phrase shared by a compound predicate.
onSundays ∷ Analysis
onSundays = analysisOf "On Sundays the villagers rested and prayed." []
  ( SimpleSentence
      { subject: single (phrase "villagers" [ the "the" ])
      , predicate: predicateOf
          ( coordinatedOf Nothing (partOf (verbOf "rested" []) Nothing)
              ( NonEmptyArray.singleton
                  (conjunction "and" (partOf (verbOf "prayed" []) Nothing))
              )
          )
          Nothing
          [ onVerb (prepPhrase "On" (phrase "Sundays" [])) ]
      }
  )

-- | S04, C17's contrast: each part with its own object.
jamesStudies ∷ Analysis
jamesStudies = analysisOf "James studies grammar and recites poems." []
  ( SimpleSentence
      { subject: single (phrase "James" [])
      , predicate: predicateOf
          ( coordinatedOf Nothing (objectPart "studies" "grammar")
              ( NonEmptyArray.singleton
                  (conjunction "and" (objectPart "recites" "poems"))
              )
          )
          Nothing
          []
      }
  )
  where
  objectPart verb object =
    partOf (verbOf verb []) (Just (single (phrase object [])))

-- | Two bare nouns joined by "and".
pair ∷ String → String → Nominal
pair first second = nominalOf
  ( coordinatedOf Nothing (phrase first [])
      (NonEmptyArray.singleton (conjunction "and" (phrase second [])))
  )
  []

-- | A predicate of one part.
onePart ∷ Verb → Maybe Nominal → Predicate
onePart verb object = predicateOf (Single (partOf verb object)) Nothing []

verbOf ∷ String → Array VerbModifier → Verb
verbOf word modifiers = { words: NonEmptyArray.singleton word, modifiers }

the ∷ String → Modifier.NounModifier
the = Modifier.Article
