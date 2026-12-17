-- | Prepositional phrases (notation reference 2.7 and 2.8, P2-T03 ruling
-- | 3, owner rulings R1 and R6). Worked with the fixed metric and the
-- | reference settings at 1600: text gap 175, hang gap 675, word padding
-- | 400, slant extension 400, 960 a code point, ascent 1280, descent 320,
-- | a light stroke of 75, an em / 16 of 100. From the slant's attachment
-- | A:
-- |
-- | - the preposition starts 387 steps along, at (1301, 1443), its box
-- |   reaching 5 × 387 + advance along the slant and growing by an angle
-- |   allowance of 2, so text keeps 102 from it;
-- | - the object's words start at the junction J plus (400, -175), the
-- |   padding being more than the inset the slant needs, 281
-- |   (`Test.Features.LayoutPhraseInset`); their box's top-left corner,
-- |   J + (400, -1455), lies 5 k - 924 along;
-- | - the junction is the least step k at which every margin holds as
-- |   drawn there (review round 3, F1). For "below" (4800), whose object
-- |   stands at the padding, that corner must lie 102 past the
-- |   preposition along the slant: 25 k ≥ 4620 + 5 (1935 + advance) +
-- |   510, so k = 1553, J = (4659, 6212). For "in" (1920) the object is
-- |   moved 2401 right (below), and its words' lower-left corner,
-- |   J + (2401, 145), lies (4 × 2401 - 3 × 145) / 5 = 1833.8 across the
-- |   slant, 376.8 past the box's far edge, 1455 + 2, at every k; the
-- |   horizontal decides: its upper-left corner, J + (0, -37.5), lies
-- |   5 k - 30 along, which must be 102 past the box's end, 1935 + 1920:
-- |   5 k ≥ 3987, so k = 798, J = (2394, 3192);
-- | - the slant ends at J and turns there into the horizontal, drawn as
-- |   one line with a mitered corner (R6), on to the object's end: for
-- |   "below", J + (400 + 4800 + 400, 0) = (10259, 6212);
-- | - "only" hangs on a slant parallel to "in", m steps of (-4, 3) from
-- |   J: the least m at which its word clears what is drawn near it by
-- |   an em / 16 plus its allowance of 2. Its word hangs the drop, 675,
-- |   below its slant's start, so its top lies 675 + 3 m below J and
-- |   clears the horizontal's lower edge, 37.5 below J, for every m ≥ 0;
-- |   it lies 1935 down its slant, past the connector; and "in"'s slant
-- |   ends at J, above it. So m = 0: "only"'s slant starts at J itself,
-- |   with no connector, and runs 1235 steps to (6099, 8132), its word at
-- |   (3695, 4635) (`Test.Features.LayoutPhraseAdverbs` tests a phrase
-- |   whose m is not 0);
-- | - "atmosphere" then moves right by Kennedy's fit (R2 c): the
-- |   descenders of "the", which hangs from it, reach 320 - 175 = 145
-- |   across their slant toward "only", whose word's upper edge lies 175 +
-- |   1280 = 1455 off "only"'s slant toward them. The two slants are
-- |   parallel, so their x apart, d, leaves d - (1455 + 145) × 5 / 4 = d -
-- |   2000 level between those edges, less 300 within a band 400 high,
-- |   which must be the em / 16: d ≥ 2400, and each band's interval is
-- |   rounded outward to whole units, so d = 2401. The object's words
-- |   start at J + (2401, -175) = (4795, 3017), and the horizontal ends at
-- |   J + (2401 + 9600 + 400, 0) = (14795, 3192);
-- | - "just" hangs from "below"'s slant exactly as "very" from "quietly"
-- |   (`Test.Features.LayoutLegs`): a leg from (537, 716) to (-1588, 716).
-- |
-- | C05's phrases, in EB Garamond, are in `Test.Features.LayoutJunctions`.
module Test.Features.LayoutPhrases (layoutPhrasesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe, fromMaybe, maybe)
import Domain.Geometry (Offset(..), Point, displace, fromInt)
import Domain.Primitive (Drawing, Primitive(..), rightward, slantDirection)
import Effect.Aff (Aff)
import Features.Layout.Style (Settings, settingsAt)
import Test.Deferred (deferred)
import Test.LayoutDiagrams (isSlanted, segmentsOf)
import Test.LayoutFixtures (Strokes, drawn, withStrokes)
import Test.LayoutLegChecks (hangsByLeg, labelNamed, ownSlant)
import Test.PhraseAnalyses (justBelowTheFalls, onlyInTheAtmosphere)
import Test.PhraseChecks (connectorsOf, horizontalOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutPhrasesSpec ∷ Spec Unit
layoutPhrasesSpec = describe "Features.Layout, prepositional phrases" do
  it "draws only parallel to in, from the junction itself"
    (deferred drawsOnlyParallel)
  it "draws just on a leg to the left from below's slant, above the junction"
    (deferred drawsJustOnALeg)

drawsOnlyParallel ∷ Unit → Aff Unit
drawsOnlyParallel _ =
  case drawn settings onlyInTheAtmosphere, withStrokes identity of
    Right [ drawing ], Right strokes → do
      map (present drawing) (workedFrom drawing "in" (onlyWorked strokes))
        `shouldEqual` Array.replicate 4 true
      horizontalStart drawing "in" `shouldEqual` from drawing "in" 2394 3192
      hangsFromJunction drawing "only" "in" `shouldEqual` true
      connectorsOf drawing `shouldEqual` []
      hangsByLeg settings.textGap drawing "only" "in"
        `shouldEqual` false
    outcome, _ → unexpected outcome
  where
  settings = referenceSettings unit

drawsJustOnALeg ∷ Unit → Aff Unit
drawsJustOnALeg _ =
  case drawn settings justBelowTheFalls, withStrokes identity of
    Right [ drawing ], Right strokes → do
      map (present drawing) (workedFrom drawing "below" (justWorked strokes))
        `shouldEqual` Array.replicate 5 true
      horizontalStart drawing "below"
        `shouldEqual` from drawing "below" 4659 6212
      hangsByLeg settings.textGap drawing "just" "below"
        `shouldEqual` true
      hangsFromJunction drawing "just" "below" `shouldEqual` false
    outcome, _ → unexpected outcome
  where
  settings = referenceSettings unit

-- | The reference settings at 1600, made when a test runs.
referenceSettings ∷ Unit → Settings
referenceSettings _ = settingsAt (fromInt 1600)

-- | Fails, showing the primitives drawn, or why nothing was.
unexpected ∷ ∀ a. Show a ⇒ Either String a → Aff Unit
unexpected outcome = fail (show outcome)

present ∷ Drawing → Primitive → Boolean
present drawing primitive = Array.elem primitive drawing.primitives

-- | The point (x, y) from the attachment of the slant carrying the
-- | label, which starts (1301, 1443) after it.
from ∷ Drawing → String → Int → Int → Maybe Point
from drawing text x y = at <$> labelNamed text drawing
  where
  at label = fromStart x label.start y

-- | The point (x, y) from the attachment of a slant whose word starts at
-- | the point given, (1301, 1443) after the attachment.
fromStart ∷ Int → Point → Int → Point
fromStart x start y = displace start offset
  where
  offset = Offset { x: fromInt (x - 1301), y: fromInt (y - 1443) }

-- | Expected primitives placed from the slant of the label given.
workedFrom
  ∷ Drawing
  → String
  → ((Int → Int → Point) → Array Primitive)
  → Array Primitive
workedFrom drawing text worked = maybe [] worked placed
  where
  placed = at <$> labelNamed text drawing
  at label x y = fromStart x label.start y

onlyWorked ∷ Strokes → (Int → Int → Point) → Array Primitive
onlyWorked { light } at =
  [ CornerPrimitive
      { from: at 0 0, corner: at 2394 3192, to: at 14795 3192, stroke: light }
  , segment (at 2394 3192) (at 6099 8132)
  , slantedLabel "only" (at 3695 4635)
  , levelLabel "atmosphere" (at 4795 3017)
  ]
  where
  segment start end = SegmentPrimitive { from: start, to: end, stroke: light }

justWorked ∷ Strokes → (Int → Int → Point) → Array Primitive
justWorked { light } at =
  [ CornerPrimitive
      { from: at 0 0, corner: at 4659 6212, to: at 10259 6212, stroke: light }
  , segment (at 537 716) (at (-1588) 716)
  , segment (at (-1588) 716) (at 2117 5656)
  , slantedLabel "just" (at (-287) 2159)
  , levelLabel "Falls" (at 5059 6037)
  ]
  where
  segment start end = SegmentPrimitive { from: start, to: end, stroke: light }

slantedLabel ∷ String → Point → Primitive
slantedLabel text start = LabelPrimitive
  { text
  , start
  , fontSize: fromInt 1600
  , direction: slantDirection
  }

levelLabel ∷ String → Point → Primitive
levelLabel text start = LabelPrimitive
  { text, start, fontSize: fromInt 1600, direction: rightward }

-- | Where the horizontal of the phrase whose preposition is the label
-- | starts: its junction.
horizontalStart ∷ Drawing → String → Maybe Point
horizontalStart drawing text = _.from <$> horizontal
  where
  gap = (referenceSettings unit).textGap
  horizontal = labelNamed text drawing >>= horizontalOf gap drawing

-- | Whether the preposition's slant ends at the phrase's junction and a
-- | slant starts there whose word is the dependent, (1301, 1443) after
-- | it. The two slants may lie in line, so the dependent's is found by
-- | where it starts rather than by `ownSlant`, which takes the first
-- | slant on the line.
hangsFromJunction ∷ Drawing → String → String → Boolean
hangsFromJunction drawing dependent preposition = fromMaybe false do
  label ← labelNamed dependent drawing
  prepositionLabel ← labelNamed preposition drawing
  prepositionSlant ← ownSlant (referenceSettings unit).textGap drawing
    prepositionLabel
  junction ← horizontalStart drawing preposition
  pure
    ( prepositionSlant.to == junction
        && Array.any (startsAt junction) (segmentsOf drawing)
        && label.start == fromStart 2602 junction 2886
    )
  where
  startsAt junction segment = segment.from == junction
    && segment.to /= junction
    && isSlanted segment
