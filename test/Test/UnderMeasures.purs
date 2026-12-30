-- | Measurings for G4d's specs that change one thing about how a line
-- | makes its phrases ready: only one part's phrases made ready, each
-- | hang of a phrase made ready counted, or a phrase's rigid shapes left
-- | out, so that no step is passed over as blocked; and, for the specs of
-- | a failed candidate, lines whose close line today's layout takes, and
-- | whether the line given was kept.
module Test.UnderMeasures
  ( readyOnlyIn
  , countedHangs
  , countingHangs
  , countedMeasurings
  , plainly
  , unblocked
  , deepDividerSettings
  , closeTakenLines
  , keptGiven
  ) where

import Prelude

import Data.Either (Either, either)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Diagram, Part(..), Role)
import Domain.Geometry (fromInt)
import Effect (Effect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Line (MeasurePart)
import Features.Layout.LineMeasure (Ready, Way(..))
import Features.Layout.Settings (MarkLength(..), Settings)
import Features.Layout.Style (Style, settingsAt)
import Test.Counted (Counted, countedCalls)
import Test.UnderFixtures
  ( Plan
  , phrase
  , phraseOn
  , plannedToday
  , plannedWith
  , refusingStartOf
  , slant
  , slotWith
  , subjectLine
  , todayMeasure
  )

-- | "s" with "in atmosphere" and "on y" before "v", whose phrases move
-- | within their stretch alone; and the same before "v" with "at z",
-- | "z" with "q", which hangs deeper than "on y", so that crossing is
-- | tried too. Today's line takes its close line on both.
closeTakenLines ∷ Array Diagram
closeTakenLines =
  [ subjectLine (Plain (slotWith "s" pair)) [ Plain (slotWith "v" []) ]
  , subjectLine (Plain (slotWith "s" pair))
      [ Plain (slotWith "v" [ phraseOn "at" (slotWith "z" [ slant "q" ]) ]) ]
  ]
  where
  pair = [ phrase "in" "atmosphere", phrase "on" "y" ]

-- | Whether the line found is today's, and whether it is narrower than
-- | the ordinary line, today's with the close line's start refused: the
-- | line given, not the ordinary line, is kept.
keptGiven
  ∷ Diagram
  → Either String Plan
  → { kept ∷ Either String Boolean, close ∷ Either String Boolean }
keptGiven diagram found =
  { kept: (==) <$> found <*> plannedToday diagram
  , close: (<) <$> widthOf found <*> widthOf ordinary
  }
  where
  ordinary = plannedWith (refusingStartOf todayMeasure) (const []) diagram
  widthOf = map _.width

-- | The line's measuring, making ready only the phrases of the part at
-- | the index given.
readyOnlyIn ∷ Int → Style → Role → MeasurePart
readyOnlyIn only style role = usual { ready = readyThere }
  where
  usual = lineMeasure style role
  readyThere index part branch attachment
    | index == only = usual.ready index part branch attachment
    | otherwise = Nothing

-- | The line planned as layout measures it, each hang of a phrase made
-- | ready to move counted.
countedHangs ∷ (Style → Role → MeasurePart) → Diagram → Effect Counted
countedHangs measuring diagram = countedCalls outcomeOf
  where
  outcomeOf count = either identity (const "planned")
    (plannedWith (countingHangs count measuring) (const []) diagram)

-- | The measuring given, its phrases' rigid shapes left out, so that no
-- | step is blocked.
unblocked ∷ (Style → Role → MeasurePart) → Style → Role → MeasurePart
unblocked measuring style role = usual { ready = readyUnblocked }
  where
  usual = measuring style role
  readyUnblocked index part branch attachment =
    map (map withoutShapes) (usual.ready index part branch attachment)
  withoutShapes ready = ready { rigid = shapeless ready }
  shapeless ready objects = noShapes <$> ready.rigid objects
  noShapes kept = kept { value = kept.value { shapes = [] } }

-- | The reference settings at 1600 with the subject divider reaching 3.5
-- | tall letters below the line, below an object at its phrase's own
-- | step: the reference divider never reaches one.
deepDividerSettings ∷ Unit → Settings
deepDividerSettings _ = (settingsAt (fromInt 1600))
  { subjectDividerDrop = HundredthsOfTallLetter 350 }

-- | The measuring given, passing phrases under plainly, with none of
-- | the shortcuts (`Features.Layout.LineMeasure`, `Way`).
plainly ∷ (Style → Role → MeasurePart) → Style → Role → MeasurePart
plainly measuring style role = (measuring style role) { way = Plainly }

-- | The line planned as the measuring given measures it, each measuring
-- | of the part at the index given counted: each lays out all the part
-- | holds, joined modifiers among it.
countedMeasurings
  ∷ Int → (Style → Role → MeasurePart) → Diagram → Effect Counted
countedMeasurings only measuring diagram = countedCalls outcomeOf
  where
  outcomeOf count = either identity (const "planned")
    (plannedWith (countingPart count only measuring) (const []) diagram)

-- | The measuring given, each measuring of the part at the index given
-- | counted.
countingPart
  ∷ (String → String)
  → Int
  → (Style → Role → MeasurePart)
  → Style
  → Role
  → MeasurePart
countingPart count only measuring style role = usual { part = counted }
  where
  usual = measuring style role
  counted asked index part
    | index == only = countedThere asked index part
    | otherwise = usual.part asked index part
  countedThere asked index part =
    const (usual.part asked index part) (count "part")

-- | The measuring given, each hang of a phrase it makes ready counted.
countingHangs
  ∷ (String → String)
  → (Style → Role → MeasurePart)
  → Style
  → Role
  → MeasurePart
countingHangs count measuring style role = usual { ready = readyCounted }
  where
  usual = measuring style role
  readyCounted index part branch attachment =
    map (map counted) (usual.ready index part branch attachment)

  counted ∷ Ready → Ready
  counted ready = ready
    { lowerable = ready.lowerable { hang = hangCounted ready } }
  hangCounted ready lowering objects =
    const (ready.lowerable.hang lowering objects) (count "hang")
