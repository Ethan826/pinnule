-- | Compound appositives written as JSON v2 by hand, for the decoding
-- | tests (`Test.Format.AnalysisCompoundAppositives`): "Love conquers."
-- | with appositives on each host P2-T05b ruling 5's table names, and
-- | chains of possessives under a compound appositive's conjunct and
-- | shared modifiers.
module Test.AppositiveJson
  ( subjectWith
  , loveWith
  , nounJson
  , compoundJson
  , compoundWithin
  , subjectForkWithCompound
  , forkOnSubject
  , objectForkWithCompound
  , phraseForkWithCompound
  , compoundOnSimple
  , possessiveWithCompound
  , accepted
  , chainedConjunct
  , chainedShared
  , nestedPath
  ) where

import Prelude

import Data.Array as Array
import Data.String (joinWith)
import Test.AnalysisJson (loveConquersWith)

-- | "Love conquers." with "Love" carrying the appositive given.
subjectWith ∷ String → String
subjectWith appositive = loveConquersWith _ { subject = loveWith appositive }

-- | "Love" with the appositive given, as JSON.
loveWith ∷ String → String
loveWith appositive = "{ \"head\": { \"noun\": \"Love\" }, \"appositive\": "
  <> appositive
  <> " }"

-- | A noun with the fields given after its head, as JSON.
nounJson ∷ String → String → String
nounJson word fields = "{ \"head\": { \"noun\": \"" <> word <> "\" }"
  <> fields
  <> " }"

-- | "a and b" as a compound appositive, the fields given after its
-- | joiners.
compoundJson ∷ String → String
compoundJson fields = "{ \"conjuncts\": [ " <> nounJson "a" ""
  <> ", "
  <> nounJson "b" ""
  <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ]"
  <> fields
  <> " }"

-- | "a and b" as a compound appositive whose second conjunct carries the
-- | appositive given.
compoundWithin ∷ String → String
compoundWithin appositive = "{ \"conjuncts\": [ " <> nounJson "a" ""
  <> ", "
  <> withAppositiveJson "b" appositive
  <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ] }"

subjectForkWithCompound ∷ String
subjectForkWithCompound = forkOnSubject (compoundJson "")

-- | A subject fork whose first conjunct carries the appositive given.
forkOnSubject ∷ String → String
forkOnSubject appositive = loveConquersWith _
  { subject = forkWith 0 appositive }

objectForkWithCompound ∷ String
objectForkWithCompound = loveConquersWith _
  { object = ", \"directObject\": " <> forkWith 1 (compoundJson "") }

-- | "Love" with a phrase whose object is a fork, its second conjunct
-- | carrying a compound appositive.
phraseForkWithCompound ∷ String
phraseForkWithCompound = loveConquersWith _
  { subject = nounJson "Love"
      ( ", \"modifiers\": [ { \"phrase\": { \"preposition\": \"of\", "
          <> "\"object\": "
          <> forkWith 1 (compoundJson "")
          <> " } } ]"
      )
  }

-- | A simple appositive carrying a compound one.
compoundOnSimple ∷ String
compoundOnSimple = withAppositiveJson "x" (compoundJson "")

-- | "Love" with a possessive carrying a compound appositive.
possessiveWithCompound ∷ String
possessiveWithCompound = "{ \"head\": { \"noun\": \"Love\" }, "
  <> "\"modifiers\": [ { \"possessive\": { \"head\": { \"noun\": \"x's\" }, "
  <> "\"appositive\": "
  <> compoundJson ""
  <> " } } ] }"

-- | What `decodedAnalysis` accepts: one on a direct object, on a phrase's
-- | object, a simple one on a fork's conjunct, and a compound one inside
-- | a phrase inside a fork's conjunct.
accepted ∷ Array String
accepted =
  [ loveConquersWith _
      { object = ", \"directObject\": " <> loveWith (compoundJson "") }
  , loveConquersWith _
      { verb = "{ \"words\": [ \"conquers\" ], \"modifiers\": [ "
          <> "{ \"phrase\": { \"preposition\": \"in\", \"object\": "
          <> loveWith (compoundJson "")
          <> " } } ] }"
      }
  , loveConquersWith _ { subject = forkWith 0 (nounJson "x" "") }
  , loveConquersWith _
      { subject = "{ \"conjuncts\": [ "
          <> nounJson "c"
            ( ", \"modifiers\": [ { \"phrase\": { \"preposition\": \"of\", "
                <> "\"object\": "
                <> loveWith (compoundJson "")
                <> " } } ]"
            )
          <> ", "
          <> nounJson "d" ""
          <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ] }"
      }
  ]

-- | "a and b" with a chain of possessives under "a", the deepest
-- | `levels` levels below the first.
chainedConjunct ∷ Int → String
chainedConjunct levels = "{ \"conjuncts\": [ "
  <> nounJson "a" (", \"modifiers\": [ " <> chainJson levels <> " ]")
  <> ", "
  <> nounJson "b" ""
  <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ] }"

-- | "a and b" sharing a chain of possessives, the deepest `levels` levels
-- | below the first.
chainedShared ∷ Int → String
chainedShared levels =
  compoundJson (", \"shared\": [ " <> chainJson levels <> " ]")

-- | The path from a possessive to the one `levels` levels below it.
nestedPath ∷ Int → String
nestedPath levels =
  joinWith "" (Array.replicate levels ".possessive.modifiers[0]")

-- | A fork of two noun phrases, the one at the index given carrying the
-- | appositive given, as JSON.
forkWith ∷ Int → String → String
forkWith index appositive = "{ \"conjuncts\": [ " <> conjunctAt 0
  <> ", "
  <> conjunctAt 1
  <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ] }"
  where
  conjunctAt at
    | at == index = withAppositiveJson "c" appositive
    | otherwise = nounJson "d" ""

-- | A noun carrying the appositive given, as JSON.
withAppositiveJson ∷ String → String → String
withAppositiveJson word appositive =
  nounJson word (", \"appositive\": " <> appositive)

-- | A possessive with `levels` possessives nested below it, as JSON.
chainJson ∷ Int → String
chainJson levels
  | levels <= 0 = "{ \"possessive\": { \"head\": { \"noun\": \"x's\" } } }"
  | otherwise = aroundChain levels

-- | A possessive around the chain one level shorter.
aroundChain ∷ Int → String
aroundChain levels = "{ \"possessive\": { \"head\": { \"noun\": \"x's\" }, "
  <> "\"modifiers\": [ "
  <> chainJson (levels - 1)
  <> " ] } }"
