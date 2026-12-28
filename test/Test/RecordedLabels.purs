-- | The conjunctions layout records on its dashed lines
-- | (`Domain.Fragment`, `Crossing`), matched to the labels a drawing
-- | draws. A conjunction stands on its dashed line as a word stands on
-- | its line, its descenders crossing it, so the oracles compare a
-- | recorded one by its ink (`Test.Metrics.inkMetrics`), and with its own
-- | dashed line by its letters above the base alone. Each record answers
-- | one label: the first, in the drawing's order, with its text, start
-- | and direction that no record has answered. A second label planted in
-- | the same place is answered by none, and keeps its full box.
-- |
-- | The dashed line ends on its last slant, and the word on that slant may
-- | cross its end with its descenders, as it crosses the slant (G4b,
-- | owner's ruling R10). So that word, the one label the slant carries
-- | (`Test.OwnLine`), meets its own dashed line with its body alone, the
-- | full box above its base. Where the slant carries two labels, neither
-- | is that word, and both keep their full box.
-- |
-- | Each recorded dashed line, likewise, answers one stroke: the first,
-- | in the drawing's order, equal to it that no record before it has
-- | answered. Only there does a recorded label, or the word on the last
-- | slant, meet the line with its body alone; an exact copy of the line
-- | planted beside it meets their full boxes (`Answered`).
module Test.RecordedLabels
  ( Answered
  , answeredIn
  , linesIn
  , recordedIn
  , recordedMetrics
  , inkBody
  , lastWordsIn
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Data.Traversable (mapAccumL)
import Data.Tuple (Tuple(..))
import Domain.Fragment (Crossing)
import Domain.Primitive (Label, Segment)
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import Test.DrawingShapes (Shape, bodyOf)
import Test.Metrics (advanceIn, inkMetrics)
import Test.OwnLine (zoneCrossers)

-- | A record not yet matched: the label layout drew and the place of its
-- | crossing among the records.
type Entry = { label ∷ Label, crossing ∷ Int }

-- | A record's dashed line, and the place among the drawing's strokes of
-- | the one stroke that answers it, if one does.
type Answered = { line ∷ Segment, at ∷ Maybe Int }

-- | Each label, in order, with the dashed line of the record that answers
-- | it, if one does.
recordedIn ∷ Array Crossing → Array Label → Array (Maybe Segment)
recordedIn crossings labels = map (map _.line)
  (answeredIn crossings [] labels)

-- | Each label, in order, with the dashed line of the record that answers
-- | it and the one stroke among those given that answers that line, if a
-- | record does.
answeredIn
  ∷ Array Crossing → Array Segment → Array Label → Array (Maybe Answered)
answeredIn crossings segments labels =
  map lineAt (mapAccumL answer entries labels).value
  where
  lines = linesIn crossings segments
  lineAt crossing = crossing >>= Array.index lines
  entries = do
    Tuple crossing recorded ← Array.mapWithIndex Tuple crossings
    label ← recorded.labels
    pure { label, crossing }

-- | Each record's dashed line, in the records' order, with the one stroke
-- | that answers it: the first equal to it that no record before has
-- | answered (owner's notes on F2, 2026-12-27).
linesIn ∷ Array Crossing → Array Segment → Array Answered
linesIn crossings segments = (mapAccumL claim [] crossings).value
  where
  claim taken crossing = claimed taken crossing.line
    (firstFree taken crossing.line)
  claimed taken line at =
    { accum: taken <> Array.fromFoldable at, value: { line, at } }
  firstFree taken line = Array.findIndex identity
    (Array.mapWithIndex (free taken line) segments)
  free taken line index segment =
    segment == line && not (Array.elem index taken)

-- | The metrics a label is compared with: its ink if a record answers
-- | it, else those given.
recordedMetrics ∷ ∀ a. TextMetrics → Maybe a → Label → TextMetrics
recordedMetrics metrics owner label =
  maybe metrics (const (inkMetrics metrics label.text)) owner

-- | A recorded label's letters above its base, by its ink, which alone
-- | must clear its own dashed line.
inkBody ∷ TextMetrics → Label → Shape
inkBody metrics label =
  { name: "label " <> show label.text
  , polygon: bodyOf (inkMetrics metrics label.text) label
  }

-- | Each label, in order, with the dashed line ending on the last slant
-- | that carries it alone, if one does, the labels measured by the
-- | metrics given and the style's text gap, and the one stroke among
-- | those given that answers that line.
lastWordsIn
  ∷ TextMetrics
  → BigInt
  → Array Crossing
  → Array Segment
  → Array Label
  → Array (Maybe Answered)
lastWordsIn metrics textGap crossings segments labels = map lineOf labels
  where
  owned = Array.catMaybes
    (Array.zipWith soleWord crossings (linesIn crossings segments))
  lineOf label = _.line <$> Array.find (eq label <<< _.word) owned
  soleWord crossing line = do
    slant ← Array.last crossing.slants
    case Array.filter (carriedBy slant) labels of
      [ word ] → Just (ownedBy line word)
      _ → Nothing
  ownedBy line word = { word, line }
  carriedBy slant label = maybe false (carries slant label)
    (advanceIn metrics label.text)
  carries slant label advance = isJust
    (zoneCrossers { label, advance, textGap } [ slant ]).carrier

-- | The records left once the label is answered, and the place of the
-- | crossing of the one that answers it, if any.
answer
  ∷ Array Entry
  → Label
  → { accum ∷ Array Entry, value ∷ Maybe Int }
answer records label = case Array.findIndex (sameLabel label) records of
  Just index → answered index
  Nothing → { accum: records, value: Nothing }
  where
  answered index =
    { accum: fromMaybe records (Array.deleteAt index records)
    , value: _.crossing <$> Array.index records index
    }

-- | Whether the record's label has the label's text, start and direction.
sameLabel ∷ Label → Entry → Boolean
sameLabel label record = record.label.text == label.text
  && record.label.start == label.start
  && record.label.direction == label.direction
