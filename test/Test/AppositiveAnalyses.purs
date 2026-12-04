-- | Compound appositives built by hand (P2-T05b): builders, the
-- | reference analysis of the Phase 2 corpus row C23 (*Key* p. 56, HL
-- | 33.10) and of the supplemental row S05, the mixed golden case
-- | (`docs/corpus/phase-2.md`).
module Test.AppositiveAnalyses
  ( bare
  , compoundOf
  , withCompound
  , lampOfLife
  , sailorsOfDover
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, NounPhrase, Sentence(..), simplePredicate)
import Domain.Grammar.Coordination (Joiner)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , NounModifier
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.Possessive (PossessiveModifier(..))
import Test.Analyses (adjective, adverb, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction, coordinatedOf, nominalOf, understood)
import Test.NameAnalyses (possessiveWith)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)

-- | A noun that nothing modifies, as an appositive's noun phrase.
bare ∷ String → AppositivePhrase
bare word = { head: Head.Noun word, modifiers: [] }

-- | A compound appositive of the first noun phrase and each later one
-- | after its joiner, with the modifiers they share.
compoundOf
  ∷ AppositivePhrase
  → NonEmptyArray { joiner ∷ Joiner, item ∷ AppositivePhrase }
  → Array NounModifier
  → Appositive
compoundOf first rest shared = CompoundAppositive { first, rest, shared }

-- | The noun phrase with the appositive given.
withCompound ∷ Appositive → NounPhrase → NounPhrase
withCompound appositive phrase = phrase { appositive = Just appositive }

-- | C23, HL 33.10: "brain, blood, and breath" the compound appositive of
-- | "wicks", its first joiner understood, and "a" on "man's" inside the
-- | phrase on "lamp".
lampOfLife ∷ Analysis
lampOfLife = analysisOf
  "The lamp of a man's life has three wicks—brain, blood, and breath."
  []
  ( clauseOf
      ( phrase "lamp"
          [ Modifier.Article "The", onNoun (prepPhrase "of" life) ]
      )
      (verb "has" [])
      (Just (withCompound wicks (phrase "wicks" [ adjective "three" ])))
      []
  )
  where
  life = phrase "life"
    [ possessiveWith (Head.Noun "man's") [ PossessiveArticle "a" ] ]
  wicks = compoundOf (bare "brain")
    ( NonEmptyArray.cons' (understood "and" (bare "blood"))
        [ conjunction "and" (bare "breath") ]
    )
    []

-- | S05, the mixed golden case (owner, 2026-12-04): a compound subject
-- | sharing a possessive with its own article and an adjective; an
-- | adverb and nested phrases on the verb; and a compound appositive on
-- | "Dover", the object of "of", whose shared modifiers "the", "ancient"
-- | and "of the realm" describe the port and the fortress as one.
sailorsOfDover ∷ Analysis
sailorsOfDover = analysisOf
  ( "The king's brave sailors and soldiers marched swiftly through the "
      <> "narrow streets of Dover, the ancient port and fortress of the "
      <> "realm."
  )
  []
  ( SimpleSentence
      { subject: nominalOf
          ( coordinatedOf Nothing (phrase "sailors" [])
              ( NonEmptyArray.singleton
                  (conjunction "and" (phrase "soldiers" []))
              )
          )
          [ possessiveWith (Head.Noun "king's") [ PossessiveArticle "The" ]
          , adjective "brave"
          ]
      , predicate: simplePredicate
          { verb:
              { words: verb "marched" []
              , modifiers:
                  [ adverb "swiftly", onVerb (prepPhrase "through" streets) ]
              }
          , directObject: Nothing
          }
      }
  )
  where
  streets = phrase "streets"
    [ Modifier.Article "the"
    , adjective "narrow"
    , onNoun (prepPhrase "of" (withCompound port (phrase "Dover" [])))
    ]
  port = compoundOf (bare "port")
    (NonEmptyArray.singleton (conjunction "and" (bare "fortress")))
    [ Modifier.Article "the"
    , adjective "ancient"
    , onNoun (prepPhrase "of" (phrase "realm" [ Modifier.Article "the" ]))
    ]
