-- | Lines built by hand for G4d's specs, an earlier phrase passing under
-- | a later one, drawn with the fixed metric at 1600 and the reference
-- | settings: a line's width and its phrases' junction steps as the line
-- | measures them (`Features.Layout.Branch.lineMeasure`), and as it
-- | measures them with no phrase made ready to move on any line it
-- | holds, today's line.
module Test.UnderFixtures
  ( Plan
  , phrase
  , phraseOn
  , phraseOnPart
  , slant
  , slotWith
  , subjectLine
  , planned
  , plannedToday
  , plannedWith
  , plannedIn
  , plannedStyled
  , todayMeasure
  , refusingLowered
  , refusingStart
  , refusingStartOf
  , relativeOf
  , fixedStyle
  , drawnUnder
  , countedDrawing
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (any)
import Data.Maybe (Maybe(..), isJust)
import Data.Variant (Variant)
import Domain.Diagram
  ( Baseline
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Slot
  )
import Domain.Geometry (Units, fromInt, toBigInt)
import Domain.Optimization.LineWidths (Clearance)
import Domain.Primitive (Drawing)
import Effect (Effect)
import Features.Layout (layout)
import Features.Layout.Branch (lineMeasure, measuresIn)
import Features.Layout.Failure (PlacementErrors, reservedCrossed)
import Features.Layout.Line (MeasurePart, WordStart(..), linePlanAt)
import Features.Layout.LineStretch (StretchContent)
import Features.Layout.Settings (Settings)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Features.Layout.Within (Passing(..), topOf)
import Domain.TextMetrics (MeasureErrors)
import JS.BigInt (BigInt)
import Test.Counted (Counted, countedCalls, countingWith)
import Test.LayoutFixtures (drawnDiagram)
import Test.Metrics (referenceMetrics)

-- | A line's width, its fragment's junction steps in tree order, and
-- | what it draws.
type Plan = { width ∷ BigInt, junctions ∷ Array Units }

-- | A phrase on a one-word object.
phrase ∷ String → String → Branch
phrase preposition object = phraseOn preposition (slotWith object [])

-- | A phrase on the object given.
phraseOn ∷ String → Slot → Branch
phraseOn preposition object = phraseOnPart preposition (Plain object)

-- | A plain modifier.
slant ∷ String → Branch
slant word = Slant { role: Secondary, word, dependents: [] }

-- | A slot with the branches given.
slotWith ∷ String → Array Branch → Slot
slotWith word branches =
  { words: NonEmptyArray.singleton word
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

-- | A clause of the subject given and the later parts after their
-- | dividers: the predicate first, then each direct object.
subjectLine ∷ Part → Array Part → Diagram
subjectLine first later = ClauseDiagram
  { role: Primary, first, rest: Array.mapWithIndex continued later }
  where
  continued index part = { divider: dividerAt index, slot: part }
  dividerAt index
    | index == 0 = SubjectPredicate Primary
    | otherwise = DirectObject Primary

-- | The clause's line as layout measures it.
planned ∷ Diagram → Either String Plan
planned diagram = plannedWith lineMeasure (const []) diagram

-- | The clause's line with no phrase made ready to move on any line it
-- | holds: today's line.
plannedToday ∷ Diagram → Either String Plan
plannedToday diagram = plannedWith todayMeasure (const []) diagram

-- | The line's measuring with no phrase made ready to move, on it or on
-- | any line it holds: a conjunct's, a clause's or an object's.
todayMeasure ∷ Style → Role → MeasurePart
todayMeasure style role =
  measuresIn ((topOf style) { lineRole = role, passing = NeverPasses })

-- | A phrase on the part given as its object.
phraseOnPart ∷ String → Part → Branch
phraseOnPart preposition object = Phrase
  { role: Secondary
  , preposition
  , dependents: []
  , object
  , phraseDependents: []
  }

-- | The clause's line measured as the function given measures it, under
-- | the frame's rows given.
plannedWith
  ∷ (Style → Role → MeasurePart)
  → (Array StretchContent → Array Clearance)
  → Diagram
  → Either String Plan
plannedWith measuring rows diagram =
  plannedIn (settingsAt (fromInt 1600)) measuring rows diagram

-- | The clause's line in the settings given, measured as the function
-- | given measures it, under the frame's rows given.
plannedIn
  ∷ Settings
  → (Style → Role → MeasurePart)
  → (Array StretchContent → Array Clearance)
  → Diagram
  → Either String Plan
plannedIn settings measuring rows diagram = do
  style ← lmap show
    ( mkStyle referenceMetrics settings
        ∷ Either (Variant (StyleErrors ())) Style
    )
  plannedStyled style measuring rows diagram

-- | The clause's line in the style given, measured as the function given
-- | measures it, under the frame's rows given.
plannedStyled
  ∷ Style
  → (Style → Role → MeasurePart)
  → (Array StretchContent → Array Clearance)
  → Diagram
  → Either String Plan
plannedStyled style measuring rows (ClauseDiagram baseline) = do
  plan ← lmap show
    ( linePlanAt style baseline.role mempty false rows
        (measuring style baseline.role)
        baseline.first
        baseline.rest
    )
  pure
    { width: toBigInt plan.width
    , junctions: (plan.atWidth plan.width).fragment.junctions
    }

-- | The line's measuring, refusing every measuring that lowers a branch.
refusingLowered ∷ Style → Role → MeasurePart
refusingLowered style role = usual { part = refused }
  where
  usual = lineMeasure style role
  refused asked index part
    | any isJust asked.lowered = Left refusal
    | otherwise = usual.part asked index part
  refusal = reservedCrossed { placement: "a test's refusal" }

-- | The line's measuring, refusing every measuring of the close line's
-- | lowered start, so that the close line is never taken.
refusingStart ∷ Style → Role → MeasurePart
refusingStart style role = refusingStartOf lineMeasure style role

-- | The measuring given, refusing every measuring of the close line's
-- | lowered start.
refusingStartOf
  ∷ (Style → Role → MeasurePart) → Style → Role → MeasurePart
refusingStartOf measuring style role = usual { part = refused }
  where
  usual = measuring style role
  refused asked index part = case asked.start of
    LoweredStart → Left refusal
    OrdinaryStart → usual.part asked index part
  refusal = reservedCrossed { placement: "a test's refusal" }

-- | A relative clause whose subject is the slot given, its predicate
-- | "v" and its object "w" the relative word.
relativeOf ∷ Slot → Baseline
relativeOf subject =
  { role: Secondary
  , first: Plain subject
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotWith "v" []) }
      , { divider: DirectObject Secondary
        , slot: Plain ((slotWith "w" []) { port = LineEnd })
        }
      ]
  }

fixedStyle ∷ Unit → Either String Style
fixedStyle _ = lmap show
  ( mkStyle referenceMetrics (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )

-- | The clause drawn with the reference settings at 1600.
drawnUnder ∷ Diagram → Either String Drawing
drawnUnder diagram = drawnDiagram (settingsAt (fromInt 1600)) diagram

-- | The clause drawn with the fixed metric, each word measured counted.
countedDrawing ∷ Diagram → Effect Counted
countedDrawing diagram = countedCalls drawnCounting
  where
  drawnCounting count = outcomeOf (countingWith count referenceMetrics)
  outcomeOf metrics = case styled metrics of
    Left _ → "no style"
    Right style → outcomeIn style
  styled metrics =
    ( mkStyle metrics (settingsAt (fromInt 1600))
        ∷ Either (Variant (StyleErrors ())) Style
    )
  outcomeIn style = case laidOut style of
    Left _ → "refused"
    Right _ → "drawn"
  laidOut style = layout style diagram ∷ Either LayoutErrors Drawing

type LayoutErrors = Variant (MeasureErrors (PlacementErrors ()))
