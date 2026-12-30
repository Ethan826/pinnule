-- | G4d ruling R35: three layers is the limit for a subject's phrase.
-- | The attempt across dividers (`Features.Layout.UnderLine`) is not
-- | made on a line where a phrase before the subject divider, one that
-- | may move (`Features.Layout.UnderLow`, `placesOf`), has more than two
-- | phrases after it on the line; there no phrase crosses. Moving within
-- | a stretch is unchanged, and so is crossing an object's tick or a
-- | complement's on a line whose subject has no such phrase (*Key* p. 58
-- | s. 9 stacks four there). In the print, p. 44 s. 4 and 14 and p. 57
-- | s. 15 have two phrases after the subject's and pass it under; p. 45
-- | s. 12 has three and keeps it level.
-- |
-- | Phrases after it are counted as they hang from the line's own words:
-- | the later ones of its own slot, those of every part past a divider,
-- | each phrase among joined modifiers, and those on the conjunct lines
-- | of a fork on the line and hanging from its merged segment. A phrase
-- | inside another's object or hanging from a modifier is not counted,
-- | nor is a plain modifier, nor anything on a clause's own line. It is
-- | a count over the diagram, made before any phrase is hung or any line
-- | solved, the plain way and by the shortcuts alike.
module Features.Layout.UnderLayers (phrasesAfterAtMost, layersRefuse) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (sum)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram
  ( Apposition(..)
  , Branch(..)
  , Conjunct
  , CoordinationBranch
  , Divider(..)
  , Fork
  , Part(..)
  , Slot
  )
import Features.Layout.UnderLow (Place, placesOf)

-- | A subject's phrase crosses only with at most this many phrases after
-- | it on the line: two, so that with its own it stands in three layers
-- | (owner, ruling R35).
phrasesAfterAtMost ∷ Int
phrasesAfterAtMost = 2

-- | Whether the attempt across dividers is not made on the line of these
-- | parts and dividers: some phrase before the subject divider that may
-- | move has more than two phrases after it. Divider i stands before
-- | part i + 1.
layersRefuse ∷ Array Part → Array Divider → Boolean
layersRefuse parts dividers = maybe false refusedBefore
  (Array.findIndex isSubject dividers)
  where
  refusedBefore subjectAt = Array.any (tooDeep subjectAt) (placesOf parts)
  tooDeep subjectAt place = place.part <= subjectAt
    && phrasesAfter parts place > phrasesAfterAtMost

isSubject ∷ Divider → Boolean
isSubject divider = case divider of
  SubjectPredicate _ → true
  _ → false

-- | The phrases after the phrase at the place, on the line's own words.
phrasesAfter ∷ Array Part → Place → Int
phrasesAfter parts place = ownLater + sum (map partPhrases later)
  where
  later = Array.drop (place.part + 1) parts
  ownLater = maybe 0 (laterPhrases place.branch)
    (Array.index parts place.part)

-- | The phrases after the branch at the index of the part's own slot.
laterPhrases ∷ Int → Part → Int
laterPhrases branch part = case part of
  Plain slot → laterInSlot branch slot
  Forked _ → 0

-- | The phrases after the branch at the index among the slot's branches.
laterInSlot ∷ Int → Slot → Int
laterInSlot branch slot =
  sum (map branchPhrases (Array.drop (branch + 1) slot.branches))

-- | The phrases hanging from the part's words.
partPhrases ∷ Part → Int
partPhrases part = case part of
  Plain slot → slotPhrases slot
  Forked fork → forkPhrases fork

-- | The phrases hanging from the slot's words and its appositive's.
slotPhrases ∷ Slot → Int
slotPhrases slot = sum (map branchPhrases slot.branches)
  + appositivePhrases slot

-- | The phrases hanging from the slot's appositive, if it has one.
appositivePhrases ∷ Slot → Int
appositivePhrases slot = case slot.appositive of
  Nothing → 0
  Just (SimpleApposition simple) → sum (map branchPhrases simple.branches)
  Just (CompoundApposition fork) → forkPhrases fork

-- | The phrases on the fork's conjunct lines and its merged segment.
forkPhrases ∷ Fork → Int
forkPhrases fork = conjunctPhrases fork.first
  + sum (map (conjunctPhrases <<< _.conjunct) (NonEmptyArray.toArray fork.rest))
  + sum (map branchPhrases fork.shared)

-- | The phrases on a conjunct's line.
conjunctPhrases ∷ Conjunct → Int
conjunctPhrases conjunct = slotPhrases conjunct.first
  + sum (map (partPhrases <<< _.slot) conjunct.rest)

-- | One for a phrase, each phrase among joined modifiers, and none for a
-- | plain modifier.
branchPhrases ∷ Branch → Int
branchPhrases branch = case branch of
  Slant _ → 0
  Phrase _ → 1
  Coordination joined → joinedPhrases joined

-- | Each phrase among joined modifiers.
joinedPhrases ∷ CoordinationBranch → Int
joinedPhrases joined = branchPhrases joined.first
  + sum (map (branchPhrases <<< _.branch) (NonEmptyArray.toArray joined.rest))
