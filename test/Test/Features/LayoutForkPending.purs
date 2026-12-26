-- | Compare the structural choice with pending entries on measured parts.
module Test.Features.LayoutForkPending (forkPendingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Diagram
  ( Apposition(..)
  , Baseline
  , Branch(..)
  , Divider(..)
  , Fork
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Features.Layout.Branch (partFragment)
import Features.Layout.ForkPending (conjunctsHoldClauses)
import Test.Deferred (deferred)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

forkPendingSpec ∷ Spec Unit
forkPendingSpec = describe "clauses pending on the parts of an opening fork" do
  for_ cases check
  where
  check (Tuple name (Tuple fork expected)) = it name $ deferred \_ →
    observed fork `shouldEqual` Right { walked: expected, measured: expected }

observed ∷ Fork → Either String { walked ∷ Boolean, measured ∷ Boolean }
observed fork = do
  style ← checkedStyle fixtureSettings
  parts ← lmap show (traverse (partFragment style fork.role) allParts)
  pure
    { walked: conjunctsHoldClauses fork
    , measured: Array.any (not <<< Array.null <<< _.fragment.pending) parts
    }
  where
  conjuncts = Array.cons fork.first
    (map _.conjunct (NonEmptyArray.toArray fork.rest))
  partsOf conjunct = Array.cons (Plain conjunct.first)
    (map _.slot conjunct.rest)
  allParts = Array.concatMap partsOf conjuncts

cases ∷ Array (Tuple String (Tuple Fork Boolean))
cases =
  [ example "counts a clause on the first word" own true
  , example "counts a clause on a direct object" (withPart object) true
  , example "counts a clause on a complement" (withPart complement) true
  , example "counts an object clause before a both-sided fork solves"
      ((withPart object) { sides = OpeningAndClosing })
      true
  , example "counts a clause two phrases down" (withBranches [ deep ]) true
  , example "leaves an inner fork's conjuncts to the inner fork"
      (withPart (object { slot = Forked own }))
      false
  , example "counts an inner fork's shared phrase"
      (withPart (object { slot = Forked shared }))
      true
  , example "leaves the fork's own shared phrases for the enclosing line"
      shared
      false
  , example "counts the compound appositive's shared phrase"
      (bare { first = { first: withAppositive, rest: [] } })
      true
  , example "finds the clause before choosing the correlative frame"
      (own { correlative = Just "both" })
      true
  ]
  where
  example name fork expected = Tuple name (Tuple fork expected)
  own = bare { first = { first: withClause, rest: [] } }
  object = { divider: DirectObject Primary, slot: Plain withClause }
  complement = object { divider = Complement Primary }
  shared = bare { shared = [ phrase (Plain withClause) ] }
  deep = phrase (Plain (with "bridges" [ phrase (Plain withClause) ]))
  withAppositive = (slotOf "cities" [])
    { appositive = Just (CompoundApposition shared) }
  withPart continuation = bare
    { first = bare.first { rest = [ continuation ] } }
  withBranches branches = bare
    { first = { first: with "roads" branches, rest: [] } }
  with word branches = (slotOf word []) { branches = branches }

bare ∷ Fork
bare =
  { role: Primary
  , joinerRole: Connector
  , sides: Opening
  , first: conjunct "roads"
  , rest: NonEmptyArray.singleton { joiner: "and", conjunct: conjunct "lanes" }
  , correlative: Nothing
  , shared: []
  }
  where
  conjunct word = { first: slotOf word [], rest: [] }

withClause ∷ Slot
withClause = (slotOf "towns" []) { clauses = [ clause ] }

clause ∷ Baseline
clause =
  { role: Secondary
  , first: Plain ((slotOf "that" []) { port = LineEnd })
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotOf "grew" []) }
      ]
  }

phrase ∷ Part → Branch
phrase object = Phrase
  { role: Secondary
  , preposition: "in"
  , dependents: []
  , object
  , phraseDependents: []
  }
