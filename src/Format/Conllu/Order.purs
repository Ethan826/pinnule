-- | Where each row may stand and what each HEAD may name (the CoNLL-U
-- | Format specification, P2-T06 ruling 1): words are numbered 1, 2, … in
-- | order; a range row stands just before its first word, runs from a
-- | lower ID to a higher one, overlaps no earlier range, and covers words
-- | that exist; an empty node `n.k` follows word `n` (0 for before the
-- | first) and the nodes `n.1` to `n.(k-1)`. A HEAD is 0 or the ID of a
-- | word, and never the word's own.
module Format.Conllu.Order
  ( orderFailures
  , headFailures
  , headOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Data.Set (Set)
import Data.Set as Set
import Domain.Dependencies
  ( EmptyPosition
  , Head
  , WordId
  , emptyAfter
  , emptyIndex
  , headWord
  , mkHead
  , wordHead
  , wordIdNumber
  )
import Format.Conllu.Failure (ConlluFailure, Field(..), failureAt)
import Format.Conllu.Rows
  ( ConlluRow
  , RowId(..)
  , field
  , natural
  , wordIdOf
  )

-- | Where the next row may stand: the next word's number, the last word
-- | a range has covered, and the last empty node after the last word.
type Place =
  { next ∷ Int
  , rangeEnd ∷ Int
  , emptyIndex ∷ Int
  , failure ∷ Maybe ConlluFailure
  }

wordOutOfOrder ∷ String
wordOutOfOrder = "words are numbered 1, 2, … in order"

rangeReversed ∷ String
rangeReversed = "a range runs from a lower ID to a higher one"

rangeOutOfPlace ∷ String
rangeOutOfPlace = "a range row stands just before its first word, "
  <> "after any earlier range"

rangeMissing ∷ String
rangeMissing = "a range covers only words that exist"

emptyOutOfPlace ∷ String
emptyOutOfPlace = "an empty node n.k follows word n and the nodes before it"

headNotWord ∷ String
headNotWord = "HEAD is 0 or the ID of a word"

ownHead ∷ String
ownHead = "a word is its own head"

-- | Each row out of place, in order, then each range that covers a word
-- | that does not exist.
orderFailures ∷ Array ConlluRow → Array ConlluFailure
orderFailures rows = Array.mapMaybe _.failure (Array.scanl placeRow start rows)
  <> Array.mapMaybe (missingMember (wordIds rows)) rows
  where
  start = { next: 1, rangeEnd: 0, emptyIndex: 0, failure: Nothing }

-- | Each complete word row whose HEAD names no word, or the word itself.
headFailures ∷ Array ConlluRow → Array ConlluFailure
headFailures rows = Array.mapMaybe (headFailure (wordIds rows)) rows

-- | The row's HEAD, if it is written as a number.
headOf ∷ ConlluRow → Maybe Head
headOf row = natural (field HeadField row) >>= mkHead

placeRow ∷ Place → ConlluRow → Place
placeRow place row = case row.id of
  WordRow id → placeWord row.line (wordIdNumber id) place
  RangeRow first last → placeRange row.line first last place
  EmptyRow position → placeEmpty row.line position place

-- | The word must be the next; the count goes on from it either way, so
-- | one missing number is one failure.
placeWord ∷ Int → Int → Place → Place
placeWord line id place = (refusedWith problem line place)
  { next = id + 1, emptyIndex = 0 }
  where
  problem = if id /= place.next then Just wordOutOfOrder else Nothing

placeRange ∷ Int → WordId → WordId → Place → Place
placeRange line firstId lastId place = (refusedWith problem line place)
  { rangeEnd = max place.rangeEnd last }
  where
  first = wordIdNumber firstId
  last = wordIdNumber lastId
  problem
    | first >= last = Just rangeReversed
    | first /= place.next || first <= place.rangeEnd = Just rangeOutOfPlace
    | otherwise = Nothing

placeEmpty ∷ Int → EmptyPosition → Place → Place
placeEmpty line position place = (refusedWith problem line place)
  { emptyIndex = index }
  where
  after = emptyAfter position
  index = emptyIndex position
  misplaced = after /= place.next - 1 || index /= place.emptyIndex + 1
  problem = if misplaced then Just emptyOutOfPlace else Nothing

-- | The place, with the row's problem, if any, refused at its ID.
refusedWith ∷ Maybe String → Int → Place → Place
refusedWith problem line place =
  place { failure = map (failureAt line IdField) problem }

-- | A range that runs forward and covers a word that does not exist.
missingMember ∷ Set WordId → ConlluRow → Maybe ConlluFailure
missingMember ids row = case row.id of
  RangeRow first last
    | first < last && covered first last /= span first last →
        Just (failureAt row.line IdField rangeMissing)
  _ → Nothing
  where
  covered first last = Set.size (Set.filter (within first last) ids)
  within first last id = id >= first && id <= last
  span first last = wordIdNumber last - wordIdNumber first + 1

-- | A complete word row whose HEAD is not 0 or a word's ID, or is its own.
headFailure ∷ Set WordId → ConlluRow → Maybe ConlluFailure
headFailure ids row = case row.id of
  WordRow id | row.complete → headFailureAt ids id row
  _ → Nothing

headFailureAt ∷ Set WordId → WordId → ConlluRow → Maybe ConlluFailure
headFailureAt ids id row =
  map (failureAt row.line HeadField) (headProblem ids id (headOf row))

headProblem ∷ Set WordId → WordId → Maybe Head → Maybe String
headProblem ids id head = case head of
  Just found
    | found == wordHead id → Just ownHead
    | maybe true (flip Set.member ids) (headWord found) → Nothing
  _ → Just headNotWord

wordIds ∷ Array ConlluRow → Set WordId
wordIds rows = Set.fromFoldable (Array.mapMaybe (wordIdOf <<< _.id) rows)
