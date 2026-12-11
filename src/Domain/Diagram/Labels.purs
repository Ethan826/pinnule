-- | Every word a diagram writes, which is every label layout measures:
-- | the words on each stretch of line, each modifier's and preposition's
-- | word, each fork's joiners, an understood one in its parentheses, and
-- | its correlative, and each coordinated modifiers' joiners the same
-- | way. Layout measures a stretch's words joined by spaces;
-- | this lists them one by one.
module Domain.Diagram.Labels (diagramLabels) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Domain.Diagram
  ( Apposition(..)
  , Baseline
  , Branch(..)
  , Conjunct
  , CoordinationBranch
  , Diagram(..)
  , Fork
  , Part(..)
  , PhraseBranch
  , SlantBranch
  , Slot
  , SlotAppositive
  )
import Domain.Diagram.Appositive (closingLabel, openingLabel)

-- | Every label of the diagram, in the order its structure gives them:
-- | "(and)" in "Anxious wives, sisters, and mothers wait." as well as
-- | "wives" and "Anxious" (P2-T04c finding F4).
diagramLabels ∷ Diagram → Array String
diagramLabels (ClauseDiagram baseline) = baselineLabels baseline

baselineLabels ∷ Baseline → Array String
baselineLabels baseline = partLabels baseline.first
  <> Array.concatMap (partLabels <<< _.slot) baseline.rest

partLabels ∷ Part → Array String
partLabels part = case part of
  Plain slot → slotLabels slot
  Forked fork → forkLabels fork

forkLabels ∷ Fork → Array String
forkLabels fork = correlative <> conjunctLabels fork.first
  <> Array.concatMap gapLabels (NonEmptyArray.toArray fork.rest)
  <> Array.concatMap branchLabels fork.shared
  where
  correlative = maybe [] Array.singleton fork.correlative
  gapLabels gap = Array.cons gap.joiner (conjunctLabels gap.conjunct)

conjunctLabels ∷ Conjunct → Array String
conjunctLabels conjunct = slotLabels conjunct.first
  <> Array.concatMap (partLabels <<< _.slot) conjunct.rest

-- | The slot's words, its branches', its appositive's, then each of its
-- | relative clauses' (P3-T02b).
slotLabels ∷ Slot → Array String
slotLabels slot = NonEmptyArray.toArray slot.words
  <> Array.concatMap branchLabels slot.branches
  <> maybe [] appositionLabels slot.appositive
  <> Array.concatMap baselineLabels slot.clauses

-- | A simple appositive's labels with its parentheses; a compound one's
-- | as a fork's, its parentheses drawn, not written (P2-T05b).
appositionLabels ∷ Apposition → Array String
appositionLabels apposition = case apposition of
  SimpleApposition appositive → simpleLabels appositive
  CompoundApposition fork → forkLabels fork

simpleLabels ∷ SlotAppositive → Array String
simpleLabels appositive =
  Array.cons (openingLabel appositive.words)
    (Array.concatMap branchLabels appositive.branches)
    <> [ closingLabel ]

branchLabels ∷ Branch → Array String
branchLabels branch = case branch of
  Slant slant → slantLabels slant
  Phrase phrase → phraseLabels phrase
  Coordination coordination → coordinationLabels coordination

slantLabels ∷ SlantBranch → Array String
slantLabels slant = Array.cons slant.word
  (Array.concatMap branchLabels slant.dependents)

phraseLabels ∷ PhraseBranch → Array String
phraseLabels phrase = Array.cons phrase.preposition
  ( Array.concatMap branchLabels phrase.dependents
      <> partLabels phrase.object
      <> Array.concatMap branchLabels phrase.phraseDependents
  )

-- | The first conjunct's labels, then each gap's label and the next
-- | conjunct's.
coordinationLabels ∷ CoordinationBranch → Array String
coordinationLabels coordination = branchLabels coordination.first
  <> Array.concatMap gapLabels (NonEmptyArray.toArray coordination.rest)
  where
  gapLabels gap = Array.cons gap.joiner (branchLabels gap.branch)
