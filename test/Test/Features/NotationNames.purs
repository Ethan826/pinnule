-- | The notation rules for names, possessives and appositives (notation
-- | reference 2.6, 2.7, 2.17 and 2.21; P2-T05 rulings 1, 3 and 4): a name
-- | is one word of its slot, its words joined by single spaces; a
-- | possessive is a `Secondary` slant under its noun whose modifiers are
-- | its dependents, to any depth, as an adjective's adverbs are; and an
-- | appositive is its slot's appositive, its words and its own
-- | modifiers' branches, the noun's branches staying the noun's.
module Test.Features.NotationNames (notationNamesSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Port(..)
  , Apposition(..)
  , Branch(..)
  , Diagram(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (AdjectivePhrase(..))
import Domain.Grammar.Possessive (PossessiveModifier(..))
import Features.Notation (diagrams)
import Features.Validate (ValidationErrors)
import Test.Analyses
  ( adverbPhrase
  , analysisOf
  , clauseOf
  , phrase
  , validated
  , verb
  )
import Test.Deferred (deferred)
import Test.NameAnalyses
  ( aFoolsBolt
  , charterOak
  , elizabethsFavorite
  , possessiveWith
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

notationNamesSpec ∷ Spec Unit
notationNamesSpec = describe "Features.Notation, names and possessives" do
  it "writes a name as one word of its slot" $ deferred \_ →
    subjects charterOak `shouldEqual` Right
      [ Just
          ( slot "Charter Oak"
              [ slant "The" [], slant "old" [], slant "historic" [] ]
          )
      ]
  it "hangs a possessive's article from the possessive's slant"
    $ deferred \_ →
        subjects aFoolsBolt `shouldEqual` Right
          [ Just (slot "bolt" [ slant "fool's" [ slant "A" [] ] ]) ]
  it "hangs a possessive's adjective and that adjective's adverb, in turn"
    $ deferred \_ →
        subjects veryOldMans `shouldEqual` Right
          [ Just
              ( slot "hat"
                  [ slant "man's"
                      [ slant "The" [], slant "old" [ slant "very" [] ] ]
                  ]
              )
          ]
  it "writes an appositive after the noun, each with its own branches"
    $ deferred \_ →
        subjects elizabethsFavorite `shouldEqual` Right
          [ Just
              ( (slot "favorite" [ slant "Elizabeth's" [] ])
                  { appositive = Just $ SimpleApposition
                      { words: NonEmptyArray.singleton "Raleigh"
                      , branches: []
                      }
                  }
              )
          ]
  where
  veryOldMans = analysisOf "The very old man's hat fell." []
    ( clauseOf
        ( phrase "hat"
            [ possessiveWith (Head.Noun "man's")
                [ PossessiveArticle "The"
                , PossessiveAdjective
                    ( AdjectivePhrase
                        { word: "old", modifiers: [ adverbPhrase "very" [] ] }
                    )
                ]
            ]
        )
        (verb "fell" [])
        Nothing
        []
    )

drawn
  ∷ Analysis → Either (Variant (ValidationErrors ())) (Array Diagram)
drawn analysis = NonEmptyArray.toArray <<< diagrams <$> validated analysis

-- | Each diagram's subject slot, if it is one.
subjects
  ∷ Analysis → Either (Variant (ValidationErrors ())) (Array (Maybe Slot))
subjects analysis = map subjectOf <$> drawn analysis

-- | The subject's slot, if it is one.
subjectOf ∷ Diagram → Maybe Slot
subjectOf (ClauseDiagram baseline) = case baseline.first of
  Plain subject → Just subject
  Forked _ → Nothing

slant ∷ String → Array Branch → Branch
slant word dependents = Slant { role: Secondary, word, dependents }

-- | A slot of one word and its branches.
slot ∷ String → Array Branch → Slot
slot word branches =
  { words: NonEmptyArray.singleton word
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
