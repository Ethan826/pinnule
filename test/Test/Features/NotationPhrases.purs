-- | The notation rules for prepositional phrases (notation reference 2.7
-- | and 2.8, P2-T03 ruling 3): a phrase hangs from its word's slot as a
-- | `Phrase` branch in the author's order among the slot's branches, its
-- | object a slot of its own whose modifiers and phrases hang from it; the
-- | adverbs of the preposition are the preposition's dependents and those
-- | of the whole phrase its phrase dependents, every one `Secondary`.
module Test.Features.NotationPhrases (notationPhrasesSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Grammar (Analysis)
import Features.Notation (diagrams)
import Features.Validate (ValidationErrors)
import Test.Analyses (validated)
import Test.Deferred (deferred)
import Test.PhraseAnalyses (justBelowTheFalls, onlyInTheAtmosphere)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

notationPhrasesSpec ∷ Spec Unit
notationPhrasesSpec = describe "Features.Notation, phrases" do
  it "hangs only from the whole phrase, and of freedom from atmosphere"
    $ deferred \_ → do
        drawn onlyInTheAtmosphere `shouldEqual` Right
          [ clause (slot "Genius" [] [])
              ( slot "can" [ "breathe" ]
                  [ slant "freely" []
                  , Phrase
                      { role: Secondary
                      , preposition: "in"
                      , dependents: []
                      , object: Plain
                          ( slot "atmosphere" []
                              [ slant "the" []
                              , phraseOf "of" (slot "freedom" [] [])
                              ]
                          )
                      , phraseDependents: [ slant "only" [] ]
                      }
                  ]
              )
          ]
  it "hangs just from the preposition alone, two phrases in order"
    $ deferred \_ → do
        drawn justBelowTheFalls `shouldEqual` Right
          [ clause
              (slot "Bridge" [] [ slant "The" [], slant "Suspension" [] ])
              ( slot "is" [ "stretched" ]
                  [ phraseOf "across"
                      (slot "river" [] [ slant "the" [], slant "Niagara" [] ])
                  , Phrase
                      { role: Secondary
                      , preposition: "below"
                      , dependents: [ slant "just" [] ]
                      , object: Plain (slot "Falls" [] [ slant "the" [] ])
                      , phraseDependents: []
                      }
                  ]
              )
          ]
  where
  phraseOf preposition object = Phrase
    { role: Secondary
    , preposition
    , dependents: []
    , object: Plain object
    , phraseDependents: []
    }

drawn
  ∷ Analysis → Either (Variant (ValidationErrors ())) (Array Diagram)
drawn analysis = NonEmptyArray.toArray <<< diagrams <$> validated analysis

slant ∷ String → Array Branch → Branch
slant word dependents = Slant { role: Secondary, word, dependents }

-- | A slot of a first word and the rest, and its branches.
slot ∷ String → Array String → Array Branch → Slot
slot first rest branches =
  { words: NonEmptyArray.cons' first rest
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

clause ∷ Slot → Slot → Diagram
clause subject predicate = ClauseDiagram
  { role: Primary
  , first: Plain subject
  , rest: [ { divider: SubjectPredicate Primary, slot: Plain predicate } ]
  }
