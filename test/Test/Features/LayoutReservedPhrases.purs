-- | A prepositional phrase's placements that move pieces down its slant
-- | respect a ray (P3-T02a ruling 3; review 1, F1; the list in
-- | `Domain.Extent`'s header), each given a ray no Phase 2 construct
-- | makes yet, by a test helper that wraps how the phrase hangs its
-- | dependents:
-- |
-- | - the object hung at its junction (`Features.Layout.Junction`), with
-- |   a ray of the preposition's adverb across the horizontal: refused;
-- | - the adverb of the whole phrase hung from its figure
-- |   (`Features.Layout.AdverbPlacing`, `AdverbOffset`), with a ray of
-- |   its own across the horizontal: refused;
-- | - a slot's words joined with a branch whose ray runs up through them
-- |   (`Features.Layout.Slot`; review 2, N2): refused.
-- |
-- | The ray starts a unit above the middle of the horizontal as the
-- | phrase draws it with no ray, and runs down across it. That placement
-- | still fails the reserved-ray check with the figure.
module Test.Features.LayoutReservedPhrases
  ( layoutReservedPhrasesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), note)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch(..)
  , Part(..)
  , PhraseBranch
  , Port(..)
  , Role(..)
  , Slot
  )
import Domain.Fragment (Fragment, lower, overlayAll, shift)
import Domain.Geometry (Point(..), divideRoundingDown, fromInt)
import Domain.Primitive (Primitive(..), Segment)
import Domain.Shear (Heading(..), Ray, rayFrom)
import Features.Layout.Branch (measuresOf)
import Features.Layout.Failure (LayoutFailure, reservedCrossed, unplaceable)
import Features.Layout.Leg (Support(..))
import Features.Layout.Phrase (Measures, hungPhrase)
import Features.Layout.Within (topOf)
import Test.Deferred (deferred)
import Features.Layout.Slot (slotFragmentWith)
import Features.Layout.Style (Style, settingsOf)
import Test.Features.LayoutReservedPlacements (boxFragment, connectorWidth)
import Test.Generators (at)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutReservedPhrasesSpec ∷ Spec Unit
layoutReservedPhrasesSpec =
  describe "Features.Layout, a phrase's placements down its slant, a ray" do
    it "refuses the object at its junction across an adverb's ray"
      $ deferred \_ → rayedPhrase "just" withAdverb
          `shouldEqual` Right
            (Left (refused "a phrase's object at its junction"))
    it "refuses a phrase figure whose adverb's ray crosses the line"
      $ deferred \_ → rayedPhrase "quickly" adverbOfPhrase
          `shouldEqual` Right
            (Left (refused "an adverb off its phrase's slant"))
    it "refuses an unrelated shape touching the rising side near its foot"
      $ deferred \_ → contactWithFigure unit `shouldEqual` Right
          (Left (unplaceable { phrase: "in town", adverb: "quickly" }))
    it "refuses a slot's words across a ray of its branch"
      $ deferred \_ → wordsAcross unit
          `shouldEqual` Right
            { rayed: Left (refused "a slot's words and branches")
            , plain: Right unit
            }

-- | "Men" with one branch, measured as a box from (0, 200) to (100, 300)
-- | below its attachment point, with a ray up from (300, 200), which
-- | runs up through the words once the branch hangs under their start
-- | (`Features.Layout.Slot`; review 2, N2); and the same box with no ray.
wordsAcross
  ∷ Unit
  → Either String
      { rayed ∷ Either LayoutFailure Unit, plain ∷ Either LayoutFailure Unit }
wordsAcross _ = do
  style ← force referenceStyle
  let
    box = boxFragment style 0 200 100 300
    up = rayFrom Upward (connectorWidth style) (at 300 200)
    measuredAs fragment =
      { measure: \_ _ _ → Right fragment
      , roleOf: const Secondary
      , lineRole: Secondary
      , clause: const (Right fragment)
      }
    slotWith fragment = unit <$ slotFragmentWith (measuredAs fragment) style
      (fromInt 0)
      ((word "Men") { branches = [ slant "old" ] })
  pure { rayed: slotWith (box { rays = [ up ] }), plain: slotWith box }

refused ∷ String → LayoutFailure
refused placement = reservedCrossed { placement }

-- | The extra box is centered on the rising side, ten (20, -21)
-- | steps from the adverb's attachment. It is beyond the upright's gap
-- | and stays on the rising side at every possible depth.
contactWithFigure ∷ Unit → Either String (Either LayoutFailure Fragment)
contactWithFigure _ = do
  style ← force referenceStyle
  let measures = withContact style (measuresOf (topOf style) Nothing)
  pure (hungPhrase measures style hanging adverbOfPhrase)
  where
  hanging = { attachment: at 0 0, role: Secondary, support: UnderWords Primary }

withContact ∷ Style → Measures → Measures
withContact style measures = measures { hang = hang }
  where
  hang hanging branch = added hanging <$> measures.hang hanging branch
  added hanging fragment = overlayAll fragment.anchors
    (NonEmptyArray.cons' fragment [ moved hanging.attachment ])
  moved (Point point) = lower (settingsOf style).bandHeight point.y
    (shift point.x (boxFragment style 199 (-211) 201 (-209)))

-- | "in town", "just" hanging from the preposition's slant.
withAdverb ∷ PhraseBranch
withAdverb = (phrase "in" "town") { dependents = [ slant "just" ] }

-- | "in town", "quickly" hanging from the whole-phrase figure.
adverbOfPhrase ∷ PhraseBranch
adverbOfPhrase = (phrase "in" "town")
  { phraseDependents = [ slant "quickly" ] }

phrase ∷ String → String → PhraseBranch
phrase preposition object =
  { role: Secondary
  , preposition
  , dependents: []
  , object: Plain (word object)
  , phraseDependents: []
  }

word ∷ String → Slot
word text =
  { words: NonEmptyArray.singleton text
  , branches: []
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

slant ∷ String → Branch
slant text = Slant { role: Secondary, word: text, dependents: [] }

-- | The phrase hung at the origin, then hung again with the slant of the
-- | word given carrying a downward ray from a unit above the middle of
-- | the horizontal as first drawn.
rayedPhrase
  ∷ String → PhraseBranch → Either String (Either LayoutFailure Fragment)
rayedPhrase rayed branch = do
  style ← force referenceStyle
  let
    plainMeasures = measuresOf (topOf style) Nothing
    hanging =
      { attachment: at 0 0, role: Secondary, support: UnderWords Primary }
  plain ← lmap show (hungPhrase plainMeasures style hanging branch)
  start ← note "no horizontal" (aboveHorizontal plain)
  let ray = rayFrom Downward (connectorWidth style) start
  pure (hungPhrase (withRay rayed ray plainMeasures) style hanging branch)

-- | The measures with the slant of the word given hung with the ray.
withRay ∷ String → Ray → Measures → Measures
withRay rayed ray measures = measures { hang = hang }
  where
  hang hanging branch = rayedIf branch <$> measures.hang hanging branch
  rayedIf branch fragment
    | isSlantOf branch = withOnly fragment
    | otherwise = fragment
  withOnly fragment = fragment { rays = [ ray ] }
  isSlantOf (Slant hung) = hung.word == rayed
  isSlantOf _ = false

-- | A unit above the middle of the phrase's horizontal.
aboveHorizontal ∷ Fragment → Maybe Point
aboveHorizontal fragment = midway <$> Array.find level
  (Array.mapMaybe lineOf fragment.primitives)
  where
  lineOf primitive = case primitive of
    SegmentPrimitive segment → Just segment
    CornerPrimitive corner → Just (cornerLine corner)
    _ → Nothing
  cornerLine corner =
    { from: corner.corner, to: corner.to, stroke: corner.stroke }

  level ∷ Segment → Boolean
  level { from: Point from, to: Point to } = from.y == to.y && from.x < to.x
  midway segment = above segment.from segment.to
  above (Point from) (Point to) = Point
    { x: divideRoundingDown (from.x <> to.x) 2, y: from.y <> fromInt (-1) }
