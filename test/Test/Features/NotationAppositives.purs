-- | The notation rules for compound appositives (notation reference 2.17,
-- | P2-T05b ruling 4): the appositive is its slot's compound appositive,
-- | a fork in its slot's role with a `Connector` joiner, each conjunct a
-- | slot of its own, each gap labeled as a fork's is, "(and)" for an
-- | understood joiner (decision 8), and the modifiers the conjuncts share
-- | hanging from its merged segment. It opens and closes again on a
-- | subject, which the line runs on from to the divider, and only opens
-- | on an object, at the end of its line.
module Test.Features.NotationAppositives (notationAppositivesSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Port(..)
  , Apposition(..)
  , Branch(..)
  , Conjunct
  , Diagram(..)
  , Fork
  , Part(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Grammar (Analysis)
import Domain.Grammar.Modifier as Modifier
import Features.Notation (diagrams)
import Test.Analyses (analysisOf, clauseOf, phrase, validated, verb)
import Test.AppositiveAnalyses (bare, compoundOf, lampOfLife, withCompound)
import Test.Compounds (conjunction)
import Test.Deferred (deferred)
import Test.PhraseAnalyses (onVerb, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

notationAppositivesSpec ∷ Spec Unit
notationAppositivesSpec =
  describe "Features.Notation, compound appositives" do
    it "opens a fork after a direct object, each gap labeled" $ deferred \_ →
      map (map objectFork) (drawn lampOfLife) `shouldEqual` Right
        [ Just
            { role: Primary
            , joinerRole: Connector
            , sides: Opening
            , first: alone "brain"
            , rest: NonEmptyArray.cons'
                { joiner: "(and)", conjunct: alone "blood" }
                [ { joiner: "and", conjunct: alone "breath" } ]
            , correlative: Nothing
            , shared: []
            }
        ]
    it "opens and closes a fork after a subject, its shared modifier hung"
      $ deferred \_ →
          map (map subjectFork) (drawn subjectCase) `shouldEqual` Right
            [ Just
                { role: Primary
                , joinerRole: Connector
                , sides: OpeningAndClosing
                , first: alone "a"
                , rest: NonEmptyArray.singleton
                    { joiner: "and", conjunct: alone "b" }
                , correlative: Nothing
                , shared: [ slant "the" ]
                }
            ]
    it "draws one on a phrase's object in the phrase's role" $ deferred \_ →
      map (map phraseObjectSides) (drawn phraseCase) `shouldEqual` Right
        [ Just { role: Secondary, sides: Opening } ]
  where
  aAndB shared = compoundOf (bare "a")
    (NonEmptyArray.singleton (conjunction "and" (bare "b")))
    shared
  subjectCase = analysisOf "Love the a and b conquers." []
    ( clauseOf
        (withCompound (aAndB [ Modifier.Article "the" ]) (phrase "Love" []))
        (verb "conquers" [])
        Nothing
        []
    )
  phraseCase = analysisOf "Love conquers in x a and b." []
    ( clauseOf (phrase "Love" []) (verb "conquers" []) Nothing
        [ onVerb (prepPhrase "in" (withCompound (aAndB []) (phrase "x" []))) ]
    )
  slant word = Slant { role: Secondary, word, dependents: [] }

-- | The diagrams of a valid analysis.
drawn ∷ Analysis → Either String (Array Diagram)
drawn analysis = bimap show diagramsOf (validated analysis)
  where
  diagramsOf valid = NonEmptyArray.toArray (diagrams valid)

-- | A conjunct of one bare noun.
alone ∷ String → Conjunct
alone word =
  { first:
      { words: NonEmptyArray.singleton word
      , branches: []
      , appositive: Nothing
      , clauses: []
      , port: NoPort
      }
  , rest: []
  }

-- | The compound appositive of the subject's slot.
subjectFork ∷ Diagram → Maybe Fork
subjectFork (ClauseDiagram baseline) = partFork baseline.first

-- | The compound appositive of the slot behind the last divider.
objectFork ∷ Diagram → Maybe Fork
objectFork (ClauseDiagram baseline) =
  Array.last baseline.rest >>= (partFork <<< _.slot)

-- | The role and sides of the compound appositive on the first phrase's
-- | object under the verb.
phraseObjectSides ∷ Diagram → Maybe { role ∷ Role, sides ∷ Sides }
phraseObjectSides (ClauseDiagram baseline) = do
  continuation ← Array.head baseline.rest
  slot ← plainOf continuation.slot
  branch ← Array.head slot.branches
  object ← phraseObject branch
  fork ← partFork object
  pure { role: fork.role, sides: fork.sides }

partFork ∷ Part → Maybe Fork
partFork part = plainOf part >>= compound

plainOf ∷ Part → Maybe Slot
plainOf part = case part of
  Plain slot → Just slot
  Forked _ → Nothing

compound ∷ Slot → Maybe Fork
compound slot = case slot.appositive of
  Just (CompoundApposition fork) → Just fork
  _ → Nothing

phraseObject ∷ Branch → Maybe Part
phraseObject branch = case branch of
  Phrase phrase → Just phrase.object
  _ → Nothing
