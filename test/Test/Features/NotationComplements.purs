-- | The notation rules for complements (P3-T01 rulings 3 to 5), against
-- | diagrams written by hand: a subjective complement follows the verb,
-- | and an objective one the object, each behind a `Complement` divider
-- | (decision 0002's order); an adjective is a slot of its own word, its
-- | adverbs hanging from it as a verb's do; a noun phrase is an object's
-- | slot; a compound opens as a fork after the divider; and a shared
-- | complement follows a predicate fork that closes again before it.
module Test.Features.NotationComplements (notationComplementsSpec) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Conjunct
  , Continuation
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Grammar (Analysis)
import Features.Notation (diagrams)
import Features.Validate (ValidationErrors)
import Test.Analyses (validated)
import Test.ComplementAnalyses
  ( bluntAndCallous
  , fascinatingAndTreacherous
  , lifeOfTheSentence
  , reallyInsane
  , slangIsVulgar
  , tastesAndSmells
  , victoriaQueen
  )
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

notationComplementsSpec ∷ Spec Unit
notationComplementsSpec = describe "Features.Notation, complements" do
  it "draws D01 as Slang | is \\ vulgar" $ deferred \_ →
    drawn slangIsVulgar `shouldEqual` clause (slot "Slang" [])
      [ verbAfter (slot "is" []), complementAfter (Plain (slot "vulgar" [])) ]
  it "draws D06 with the object before the complement" $ deferred \_ →
    drawn victoriaQueen `shouldEqual` clause (slot "They" [])
      [ verbAfter (slot "made" [])
      , { divider: DirectObject Primary, slot: Plain (slot "Victoria" []) }
      , complementAfter (Plain (slot "queen" []))
      ]
  it "hangs a noun complement's modifiers and phrases from it (D02)"
    $ deferred \_ →
        drawn lifeOfTheSentence `shouldEqual` clause
          (slot "verb" [ slant "The" [] ])
          [ verbAfter (slot "is" [])
          , complementAfter
              (Plain (slot "life" [ slant "the" [], ofTheSentence ]))
          ]
  it "hangs an adjective complement's adverb, and the adverb's own"
    $ deferred \_ →
        drawn reallyInsane `shouldEqual` clause (slot "Critics" [])
          [ verbAfter (slot "thought" [])
          , { divider: DirectObject Primary, slot: Plain (slot "Hamlet" []) }
          , complementAfter
              ( Plain
                  (slot "insane" [ slant "really" [ slant "not" [] ] ])
              )
          ]
  it "opens a compound complement as a fork after the divider (D03, D07)"
    $ deferred \_ → do
        drawn fascinatingAndTreacherous `shouldEqual` clause
          (slot "sea" [ slant "The" [] ])
          [ verbAfter (slot "is" [])
          , complementAfter (opening "fascinating" "treacherous")
          ]
        drawn bluntAndCallous `shouldEqual` clause (slot "Custom" [])
          [ verbAfter (slot "renders" [])
          , { divider: DirectObject Primary
            , slot: Plain (slot "feelings" [ slant "the" [] ])
            }
          , complementAfter (opening "blunt" "callous")
          ]
  it "closes the predicate's fork before a shared complement (D05)"
    $ deferred \_ →
        drawn tastesAndSmells `shouldEqual` clause
          (slot "apple" [ slant "The" [] ])
          [ { divider: SubjectPredicate Primary
            , slot: fork OpeningAndClosing "tastes" "smells"
            }
          , complementAfter (Plain (slot "delicious" []))
          ]
  where
  ofTheSentence = Phrase
    { role: Secondary
    , preposition: "of"
    , dependents: []
    , object: Plain (slot "sentence" [ slant "the" [] ])
    , phraseDependents: []
    }
  opening = fork Opening

drawn
  ∷ Analysis → Either (Variant (ValidationErrors ())) (NonEmptyArray Diagram)
drawn analysis = diagrams <$> validated analysis

clause
  ∷ Slot
  → Array Continuation
  → Either (Variant (ValidationErrors ())) (NonEmptyArray Diagram)
clause first rest = Right
  ( NonEmptyArray.singleton
      (ClauseDiagram { role: Primary, first: Plain first, rest })
  )

verbAfter ∷ Slot → Continuation
verbAfter verb = { divider: SubjectPredicate Primary, slot: Plain verb }

complementAfter ∷ Part → Continuation
complementAfter part = { divider: Complement Primary, slot: part }

-- | Two one-word conjuncts joined by "and", on the sides given.
fork ∷ Sides → String → String → Part
fork sides first second = Forked
  { role: Primary
  , joinerRole: Connector
  , sides
  , first: alone first
  , rest: NonEmptyArray.singleton { joiner: "and", conjunct: alone second }
  , correlative: Nothing
  , shared: []
  }
  where
  alone ∷ String → Conjunct
  alone word = { first: slot word [], rest: [] }

slot ∷ String → Array Branch → Slot
slot word branches =
  { words: NonEmptyArray.singleton word
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

slant ∷ String → Array Branch → Branch
slant word dependents = Slant { role: Secondary, word, dependents }
