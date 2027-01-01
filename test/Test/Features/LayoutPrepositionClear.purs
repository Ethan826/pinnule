-- | G4e: a preposition's word moved down its slant
-- | (`Features.Layout.PrepositionPlace`) is clear where it is drawn, and
-- | the junction's search still checks it where it stood before. The
-- | phrase hangs under a line of words at the origin, in the fixed metric
-- | at 1600, from the step asked, as layout makes it ready
-- | (`Features.Layout.Branch.conjunctPrepared`); what it draws is checked
-- | by the drawings' own clearance oracle (`Test.DrawingChecks`), from
-- | its primitives and the metric alone, apart from layout's code.
-- |
-- | - "in x" just past b, where the move is capped at s - b, less than
-- |   half of s - c: its word clears the object's line and words.
-- | - A fork and a compound appositive as the object, fitted beside the
-- |   slant with the word well down it: their words clear it too. Fitted
-- |   beside the word where it stood before, they stand nearer the slant
-- |   and meet it.
-- | - "in x" with an adverb of the whole phrase, "only", which hangs its
-- |   figure below the junction: the figure clears the moved word.
-- | - The junction found from a floor, for a plain object, a fork and a
-- |   compound appositive: the step the search found before G4e, kept
-- |   here. While the move is capped at s - b, a search read from the
-- |   moved word finds these same steps (coordinator's ruling R16), so
-- |   this pins the search's result, not which place it reads.
module Test.Features.LayoutPrepositionClear
  ( layoutPrepositionClearSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..))
import Data.String as String
import Data.Traversable (traverse)
import Domain.Diagram
  ( Apposition(..)
  , Branch(..)
  , Fork
  , Part(..)
  , PhraseBranch
  , Role(..)
  , Sides(..)
  )
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingDown
  , fromInt
  , negateUnits
  )
import Effect.Aff (Aff)
import Features.Layout.Branch (conjunctPrepared)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering (Lowering(..))
import Features.Layout.ObjectCache (noObjects)
import Features.Layout.Precision (Precision(..))
import Features.Layout.PrepositionPlace
  ( carryingSteps
  , lowestBound
  , movedSteps
  )
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Style (Style, sizeOf, textGapFor)
import Features.Layout.TextBox (TextSize)
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaultsWith)
import Test.LayoutFixtures (referenceStyle)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)
import Test.UnderFixtures (slant, slotWith)

-- | What the phrase draws hung from a step: the step its junction takes,
-- | and the clearance oracle's faults.
type Checked = { junction ∷ Maybe Units, faults ∷ Array String }

-- | How many steps past b the phrase is hung from, one after another.
farPast ∷ Int
farPast = 30

-- | The floor the junction's search starts from, for the kept steps.
floor ∷ Int
floor = 2000

layoutPrepositionClearSpec ∷ Spec Unit
layoutPrepositionClearSpec =
  describe "Features.Layout, a preposition's word clear where it is drawn" do
    -- b - c is 9 for "in": from b + 1 to b + 4 half of s - c is 5 to 6,
    -- and the move is s - b, 1 to 4.
    it "clears the object's line and words with the move capped" $ withStyle
      \style → do
        let
          b = bOf style
          steps = map (\past → b <> fromInt past) [ 1, 2, 3, 4 ]
        traverse (checkedAt style (plainPhrase [])) steps
          `shouldEqual` pure (map clearAt steps)
        map (cappedAt style) steps `shouldEqual` map (const true) steps
    it "clears a fork's words fitted beside the slant" $ withStyle \style →
      clearPast style (phraseOn (Forked fork))
    it "clears a compound appositive's words fitted beside the slant"
      $ withStyle \style → clearPast style (phraseOn appositive)
    it "hangs an adverb of the whole phrase clear of the moved word"
      $ withStyle \style → clearPast style (plainPhrase [ slant "only" ])
    -- Kept from the search before G4e, the same phrase, object and floor:
    -- from each floor from b - 5 to b + 30, and from 2000, the junction
    -- takes the floor itself.
    it "finds the junction it found before G4e, from a floor" $ withStyle
      \style →
        map (junctionsFrom style <<< phraseOn) objects
          `shouldEqual` map (const (pure (map Just (floors style)))) objects
  where
  objects = [ Plain (slotWith "x" []), Forked fork, appositive ]
  appositive = Plain ((slotWith "x" []) { appositive = Just compound })
  compound = CompoundApposition fork
  junctionsFrom style phrase =
    traverse (map _.junction <<< checkedAt style phrase) (floors style)

-- | Floors from 5 steps above b to `farPast` steps past it, and one far
-- | down the slant.
floors ∷ Style → Array Units
floors style =
  map (\past → bOf style <> fromInt past)
    (Array.range nearFloor farPast)
    <> [ fromInt floor ]

-- | How many steps above b the floors start: a negative count.
nearFloor ∷ Int
nearFloor = -5

-- | Nothing drawn out of place, the junction at the step.
clearAt ∷ Units → Checked
clearAt step = { junction: Just step, faults: [] }

-- | "in" with the object given, no adverb.
phraseOn ∷ Part → PhraseBranch
phraseOn object =
  { role: Secondary
  , preposition: "in"
  , dependents: []
  , object
  , phraseDependents: []
  }

-- | "in x" with the adverbs of the whole phrase given.
plainPhrase ∷ Array Branch → PhraseBranch
plainPhrase adverbs =
  (phraseOn (Plain (slotWith "x" []))) { phraseDependents = adverbs }

-- | "x and y", a fork in the phrase's role.
fork ∷ Fork
fork =
  { role: Secondary
  , joinerRole: Connector
  , sides: Closing
  , first: { first: slotWith "x" [], rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: slotWith "y" [], rest: [] } }
  , correlative: Nothing
  , shared: []
  }

-- | The phrase hung from the step, and what the oracle finds in it that
-- | names the preposition's label. A fork's conjunction on its dashed
-- | line crosses the phrase's horizontal, the fork's stem, where the
-- | fragment is checked alone, without the records a whole drawing has;
-- | that is the fork's, whatever the word does.
checkedAt ∷ Style → PhraseBranch → Units → Either String Checked
checkedAt style phrase step = lmap show do
  ready ← conjunctPrepared (Exact []) style 0 anchor (Phrase phrase)
  hung ← ready.hang (Just (FromStep step)) noObjects
  pure
    { junction: Array.head hung.value.junctions
    , faults: Array.filter namesWord (faultsIn style hung.value)
    }
  where
  namesWord fault = String.contains (Pattern wordLabel) fault
  wordLabel = "\"" <> phrase.preposition <> "\""

-- | The clearance oracle's faults in what the fragment draws, told the
-- | conjunctions layout recorded on dashed lines, as for a whole drawing.
faultsIn ∷ Style → Fragment → Array String
faultsIn style fragment = clearanceFaultsWith fragment.crossings
  referenceMetrics
  (textGapFor style Secondary)
  { bounds: fragment.bounds, primitives: fragment.primitives }

-- | Whether at the step the move is s - b, less than half of s - c.
cappedAt ∷ Style → Units → Boolean
cappedAt style step = moved == step <> negateUnits (bOf style)
  && moved > mempty
  && moved < half
  where
  moved = movedSteps style anchor (sizeIn style) step
  half = divideRoundingDown (step <> negateUnits (cOf style)) 2

-- | b for "in".
bOf ∷ Style → Units
bOf style = lowestBound style anchor (sizeIn style)

-- | The phrase hung from each step from b + 1 to `farPast` steps past b,
-- | its word moved down its slant, nearest the junction at 2b - c, clear.
clearPast ∷ Style → PhraseBranch → Aff Unit
clearPast style phrase = traverse (checkedAt style phrase) steps
  `shouldEqual` pure (map clearAt steps)
  where
  steps = map (\past → bOf style <> fromInt past) (Array.range 1 farPast)

-- | c for "in", where the move starts.
cOf ∷ Style → Units
cOf style = carryingSteps style anchor (sizeIn style)

-- | The size "in" has in the style, or nothing measured.
sizeIn ∷ Style → TextSize
sizeIn style = either (const zeroSize) identity (sizeOf style "in")
  where
  zeroSize = { advance: mempty, ascent: mempty, descent: mempty }

-- | A slant hanging at the origin under a line of words.
anchor ∷ Hanging
anchor =
  { attachment: Point { x: fromInt 0, y: fromInt 0 }
  , role: Secondary
  , support: UnderWords Primary
  }

-- | The check run with the reference style when the test runs.
withStyle ∷ (Style → Aff Unit) → Aff Unit
withStyle check = deferred \_ → either fail check (force referenceStyle)
