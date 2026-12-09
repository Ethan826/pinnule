-- | The gallery's complement analyses (P3-T01 ruling 7) built by hand, as
-- | `docs/gallery/<name>.json` must decode. None is a corpus sentence.
module Test.ComplementGallery
  ( gardenLooksLovely
  , roadLongAndDusty
  , breadLookedAndSmelled
  , electedMaryCaptain
  ) where

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, ComplementedPart, Predicate, Verb)
import Domain.Grammar.Complement (Complement(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Modifier (NounModifier(..), singleNominal)
import Test.Analyses (adjective, adverbPhrase, phrase)
import Test.ComplementAnalyses
  ( adjectiveOf
  , attributesOf
  , complementedOf
  , nounOf
  , oneClause
  , partWith
  )
import Test.Compounds (conjunction, coordinatedOf)

-- | "The little garden looks very lovely.": an adjective with an adverb.
gardenLooksLovely ∷ Analysis
gardenLooksLovely = oneClause "The little garden looks very lovely."
  (phrase "garden" [ Article "The", adjective "little" ])
  ( single
      ( partWith (verbOf "looks") Nothing
          ( Just
              ( Subjective
                  (Single (adjectiveOf "lovely" [ adverbPhrase "very" [] ]))
              )
          )
      )
  )

-- | "The road was long and dusty.": a compound subjective complement.
roadLongAndDusty ∷ Analysis
roadLongAndDusty = oneClause "The road was long and dusty."
  (phrase "road" [ Article "The" ])
  ( single
      ( partWith (verbOf "was") Nothing
          ( Just
              ( Subjective
                  ( attributesOf (adjectiveOf "long" [])
                      (adjectiveOf "dusty" [])
                  )
              )
          )
      )
  )

-- | "The bread looked and smelled fresh.": a shared complement.
breadLookedAndSmelled ∷ Analysis
breadLookedAndSmelled = oneClause "The bread looked and smelled fresh."
  (phrase "bread" [ Article "The" ])
  ( complementedOf parts Nothing (Just (Single (adjectiveOf "fresh" []))) []
  )
  where
  parts = coordinatedOf Nothing (bare "looked")
    (NonEmptyArray.singleton (conjunction "and" (bare "smelled")))
  bare word = partWith (verbOf word) Nothing Nothing

-- | "The members elected Mary captain.": a noun as objective complement.
electedMaryCaptain ∷ Analysis
electedMaryCaptain = oneClause "The members elected Mary captain."
  (phrase "members" [ Article "The" ])
  ( single
      ( partWith (verbOf "elected")
          (Just (singleNominal (phrase "Mary" [])))
          (Just (Objective (Single (nounOf (phrase "captain" [])))))
      )
  )

single ∷ ComplementedPart → Predicate
single part = complementedOf (Single part) Nothing Nothing []

verbOf ∷ String → Verb
verbOf word = { words: NonEmptyArray.singleton word, modifiers: [] }
