-- | Lines built by hand for the close line's specs (G4c), drawn with the
-- | fixed metric at 1600 and the reference settings: a crowded subject,
-- | the subjects it excludes, and the line's width measured as usual,
-- | with every lowered measuring refused, or with another part measured
-- | lowered in its place.
module Test.CloseLineFixtures
  ( crowded
  , crowdedSlot
  , phraseLast
  , inClause
  , withAppositive
  , withClause
  , forkedSubject
  , subjectRest
  , objectRest
  , widthsOf
  , widthsWith
  , refusing
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Apposition(..)
  , Baseline
  , Branch(..)
  , Continuation
  , Diagram
  , Divider(..)
  , Fork
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Geometry (fromInt, toBigInt)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Failure (reservedCrossed)
import Features.Layout.Line (MeasurePart, WordStart(..), linePlanAt)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt (BigInt)
import Test.LayoutDiagrams (clause, slotOf)
import Test.Metrics (referenceMetrics)

-- | "a" with "m", "n" and "o", before "v" with "p".
crowded ∷ Diagram
crowded = clause crowdedSlot (slotOf "v" [ "p" ]) []

crowdedSlot ∷ Slot
crowdedSlot = slotOf "a" [ "m", "n", "o" ]

-- | "a" with "m" and "in xxxxxxxx" last, before "v" with "p" and "q".
phraseLast ∷ Diagram
phraseLast = clause
  ( (slotOf "a" [ "m" ])
      { branches = Array.snoc (slotOf "a" [ "m" ]).branches phrase }
  )
  (slotOf "v" [ "p", "q" ])
  []
  where
  phrase = Phrase
    { role: Secondary
    , preposition: "in"
    , dependents: []
    , object: Plain (slotOf "xxxxxxxx" [])
    , phraseDependents: []
    }

-- | The subject "s" holding a relative clause whose subject is the slot
-- | given, its predicate "v" and its object "w" the relative word.
inClause ∷ Slot → Diagram
inClause subject = clause ((slotOf "s" []) { clauses = [ relative subject ] })
  (slotOf "v" [])
  []

relative ∷ Slot → Baseline
relative subject =
  { role: Secondary
  , first: Plain subject
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotOf "v" []) }
      , { divider: DirectObject Secondary
        , slot: Plain ((slotOf "w" []) { port = LineEnd })
        }
      ]
  }

withAppositive ∷ Slot
withAppositive = crowdedSlot
  { appositive = Just
      (SimpleApposition { words: NonEmptyArray.singleton "b", branches: [] })
  }

withClause ∷ Slot
withClause = crowdedSlot { clauses = [ relative (slotOf "b" []) ] }

-- | "a" and "b" with "m", "n" and "o" shared.
forkedSubject ∷ Fork
forkedSubject =
  { role: Primary
  , joinerRole: Connector
  , sides: Closing
  , first: { first: slotOf "a" [], rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: slotOf "b" [], rest: [] } }
  , correlative: Nothing
  , shared: crowdedSlot.branches
  }

subjectRest ∷ Array Continuation
subjectRest =
  [ { divider: SubjectPredicate Primary, slot: Plain (slotOf "v" [ "p" ]) } ]

objectRest ∷ Array Continuation
objectRest =
  [ { divider: DirectObject Primary, slot: Plain (slotOf "v" [ "p" ]) } ]

-- | The line's width as measured, and with every lowered measuring
-- | refused.
widthsOf
  ∷ Part
  → Array Continuation
  → Either String { usual ∷ BigInt, refused ∷ BigInt }
widthsOf first rest = do
  style ← fixedStyle unit
  usual ← widthWith style (lineMeasure style Primary) first rest
  refused ← widthWith style (refusing style) first rest
  pure { usual, refused }

-- | The line's width, its first part measured lowered as the part given.
widthsWith
  ∷ Part
  → Part
  → Array Continuation
  → Either String { usual ∷ BigInt, refused ∷ BigInt }
widthsWith lowered first rest = do
  style ← fixedStyle unit
  usual ← widthWith style (replacing style lowered) first rest
  pure { usual, refused: usual }

widthWith
  ∷ Style → MeasurePart → Part → Array Continuation → Either String BigInt
widthWith style measure first rest = lmap show
  ( (toBigInt <<< _.width) <$> linePlanAt style Primary mempty false
      (const [])
      measure
      first
      rest
  )

-- | The line's measuring, refusing every lowered measurement.
refusing ∷ Style → MeasurePart
refusing style = usual { part = refused }
  where
  usual = lineMeasure style Primary
  refused asked index part = case asked.start of
    LoweredStart → Left refusal
    OrdinaryStart → usual.part asked index part
  refusal = reservedCrossed { placement: "a test's refusal" }

-- | The line's measuring, the lowered one of the part given instead.
replacing ∷ Style → Part → MeasurePart
replacing style lowered = usual { part = replaced }
  where
  usual = lineMeasure style Primary
  replaced asked index part = case asked.start of
    LoweredStart → usual.part asked index lowered
    OrdinaryStart → usual.part asked index part

fixedStyle ∷ Unit → Either String Style
fixedStyle _ = lmap show
  ( mkStyle referenceMetrics (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )
