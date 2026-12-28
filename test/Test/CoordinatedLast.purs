-- | What the tests of joined modifiers' last conjunct share
-- | (`Test.Features.LayoutCoordinatedLast`,
-- | `Test.Features.LayoutCoordinatedDeep`,
-- | `Test.Features.LayoutCoordinatedModified`): a branch under "sin" in
-- | "men sin", alone or joined after another, and where a slant's word
-- | starts, where the slant ends and where a phrase's object starts, each
-- | from the slant's top, read from the drawing.
module Test.CoordinatedLast
  ( Hung
  , Vector
  , withStyle
  , withSettings
  , narrow
  , plain
  , phraseOf
  , joined
  , joinedAfter
  , alone
  , understoodGroup
  , hungIn
  , objectFrom
  , recordedAsDrawn
  , slantTops
  , fromTo
  , vectorAt
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, hush, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String as String
import Data.Variant (Variant)
import Domain.Diagram (Branch(..), Diagram, Part(..), Role(..))
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive (Drawing, Segment)
import Domain.TextMetrics (TextMetrics, mkLength, noLength)
import Effect.Aff (Aff)
import Features.Layout (Crossed)
import Features.Layout.Settings (Settings)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsOf)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CoordinationLayout (checkedOf)
import Test.LayoutDiagrams (clause, segmentsOf, slotOf)
import Test.LayoutFixtures (fixtureSettings)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (referenceMetrics)
import Test.Spec.Assertions (fail)

-- | Where a slant's word starts and where the slant ends, each from the
-- | slant's top.
type Hung = { word ∷ Vector, end ∷ Vector }

type Vector = { x ∷ BigInt, y ∷ BigInt }

-- | The fixed metric at 1600 whose code points advance 100 each, so that
-- | a one-letter word's slant ends above the dashed line's lower edge.
narrow ∷ TextMetrics
narrow = referenceMetrics { advance = narrowAdvance }
  where
  narrowAdvance text = Right
    (fromMaybe noLength (mkLength (fromInt (100 * String.length text))))

-- | "m", "n" and "o" joined under "powers" by two x's: words short enough
-- | that their extents ask less than the least distance between slants.
understoodGroup ∷ Diagram
understoodGroup = clause
  ( (slotOf "powers" [])
      { branches =
          [ Coordination
              { role: Secondary
              , joinerRole: Connector
              , first: plain "m"
              , rest: NonEmptyArray.cons' (gap "n") [ gap "o" ]
              }
          ]
      }
  )
  (slotOf "are" [])
  []
  where
  gap word = { joiner: "x", branch: plain word }

-- | Where the slants leaving the line at 0 start, left to right.
slantTops ∷ Crossed → Array BigInt
slantTops checked =
  Array.sort (map (_.x <<< vectorAt <<< _.from) onLine)
  where
  onLine = Array.filter fromLine (Array.filter alongSlant segments)
  segments = segmentsOf checked.drawing
  fromLine segment = (vectorAt segment.from).y == zero

-- | Whether a segment runs down a slant, rightward.
alongSlant ∷ Segment → Boolean
alongSlant segment = BigInt.fromInt 56 * run.x == BigInt.fromInt 33 * run.y
  && run.x > zero
  where
  run = fromTo segment.from segment.to

-- | The check run with the metric's style at the fixtures' settings.
withStyle ∷ TextMetrics → (Style → Aff Unit) → Aff Unit
withStyle = withSettings fixtureSettings

-- | The check run with the metric's style at the settings given.
withSettings ∷ Settings → TextMetrics → (Style → Aff Unit) → Aff Unit
withSettings settings metrics check = either (fail <<< show) check styled
  where
  styled = mkStyle metrics settings ∷ Either Refusal Style

type Refusal = Variant (StyleErrors ())

plain ∷ String → Branch
plain word = Slant { role: Secondary, word, dependents: [] }

phraseOf ∷ String → String → Branch
phraseOf preposition object = Phrase
  { role: Secondary
  , preposition
  , object: Plain (slotOf object [])
  , dependents: []
  , phraseDependents: []
  }

-- | "men sin", the branch given joined after "deliberately" under "sin".
joined ∷ Branch → Diagram
joined = joinedAfter (plain "deliberately")

-- | "men sin", the second branch given joined after the first under
-- | "sin" by "and".
joinedAfter ∷ Branch → Branch → Diagram
joinedAfter first last = alone
  ( Coordination
      { role: Secondary
      , joinerRole: Connector
      , first
      , rest: NonEmptyArray.singleton { joiner: "and", branch: last }
      }
  )

-- | "men sin", the branch given alone under "sin".
alone ∷ Branch → Diagram
alone branch = clause (slotOf "men" [])
  ((slotOf "sin" []) { branches = [ branch ] })
  []

-- | Where the word given starts and its slant ends, from its slant's top.
hungIn ∷ Style → String → Diagram → Maybe Hung
hungIn style word diagram = do
  drawing ← _.drawing <$> hush (checkedOf style diagram)
  label ← labelNamed word drawing
  slant ← ownSlant (settingsOf style).textGap drawing label
  pure
    { word: fromTo slant.from label.start
    , end: fromTo slant.from slant.to
    }

-- | The slant carrying the word given in the drawing, or why none does,
-- | with the style's text gap.
slantOf ∷ Style → Drawing → String → Either String Segment
slantOf style drawing word = do
  label ← note ("no " <> word) (labelNamed word drawing)
  note ("no slant for " <> word)
    (ownSlant (settingsOf style).textGap drawing label)

-- | Where the object given starts from the slant of the preposition
-- | given.
objectFrom ∷ Style → String → String → Diagram → Maybe Vector
objectFrom style preposition object diagram = do
  drawing ← _.drawing <$> hush (checkedOf style diagram)
  word ← labelNamed preposition drawing
  slant ← ownSlant (settingsOf style).textGap drawing word
  found ← labelNamed object drawing
  pure (fromTo slant.from found.start)

-- | Whether the dashed line's last recorded slant is the word's, as drawn.
recordedAsDrawn ∷ Style → String → Diagram → Either String Boolean
recordedAsDrawn style word diagram = do
  checked ← checkedOf style diagram
  slant ← slantOf style checked.drawing word
  crossing ← note "no crossing" (Array.head checked.crossings)
  pure (Array.last crossing.slants == Just slant)

fromTo ∷ Point → Point → Vector
fromTo from to = { x: end.x - start.x, y: end.y - start.y }
  where
  start = vectorAt from
  end = vectorAt to

vectorAt ∷ Point → Vector
vectorAt (Point point) = { x: toBigInt point.x, y: toBigInt point.y }
