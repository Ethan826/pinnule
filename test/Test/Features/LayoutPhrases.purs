-- | Worked prepositional phrases with the fixed metric at 1600.
-- | The heavy center gap is 225 and the light one 188; the fixed tall
-- | letter is 1120. Write q = (33x + 56y) / 65 for distance along a slant.
-- |
-- | - The preposition starts at (1187,1644): the normal gap is 188 and
-- |   q = 2019 is nearest to 1.7 × 1120 + 75 × 65 / 56. The 1920-unit
-- |   "in" needs q ≥ 2019 + 1920 + 1456 + 38 × 65 / 56 at its junction,
-- |   so it turns at step 84, (2772,4704). The advance of "below" is
-- |   4800 instead, yielding step 128, (4224,7168). Both satisfy the
-- |   old clearance margins at those steps.
-- | - "only" hangs from the junction at the nearest exact-gap point
-- |   (725,860), q = 1109. Its word box begins over 200 below the
-- |   horizontal, so no connector is needed. The slant runs 85 steps,
-- |   the least covering q + 3840 + 0.46 × 1120.
-- | - The band fit separates "only" and "the" under "atmosphere" by
-- |   ceil((65 × 1600 + 33 × 400) / 56) + 100, plus one for the band
-- |   intervals' outward rounding, or 2194. The object's baseline is
-- |   188 above its line, which ends after 2194 + 9600 + 400.
-- | - "just" leaves "below" on the leg at step 13, as in the worked leg
-- |   example. The leg reaches from (429,728) to (-1545,728). The word
-- |   takes the same offset and tail as "only" from that corner.
-- |   "Falls" takes the usual padding of 400, advance 4800 and end
-- |   padding 400. C05 in EB Garamond is in LayoutJunctions.
module Test.Features.LayoutPhrases (layoutPhrasesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Geometry (Offset(..), Point, displace, fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing, Primitive(..), rightward, slantDirection)
import Effect.Aff (Aff)
import Features.Layout.Style (Settings, settingsAt)
import JS.BigInt as BigInt
import Test.Analyses (adverbPhrase, analysisOf, clauseOf, phrase, verb)
import Test.Deferred (deferred)
import Test.LayoutDiagrams (isSlanted, segmentsOf)
import Test.LayoutFixtures (Strokes, drawn, withStrokes)
import Test.LayoutLegChecks (hangsByLeg, labelNamed, ownSlant)
import Test.PhraseAnalyses
  ( justBelowTheFalls
  , onVerb
  , onlyInTheAtmosphere
  , prepPhraseWith
  , the
  )
import Test.PhraseChecks (connectorsOf, horizontalOf, yOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutPhrasesSpec ∷ Spec Unit
layoutPhrasesSpec = describe "Features.Layout, prepositional phrases" do
  it "draws only parallel to in, from the junction itself"
    (deferred drawsOnlyParallel)
  it "draws just on a leg to the left from below's slant, above the junction"
    (deferred drawsJustOnALeg)
  it "turns by at the first step below right with an em / 16 gap"
    (deferred clearsRight)

drawsOnlyParallel ∷ Unit → Aff Unit
drawsOnlyParallel _ =
  case drawn settings onlyInTheAtmosphere, withStrokes identity of
    Right [ drawing ], Right strokes → do
      map (present drawing) (workedFrom drawing "in" (onlyWorked strokes))
        `shouldEqual` Array.replicate 4 true
      horizontalStart drawing "in" `shouldEqual` from drawing "in" 2772 4704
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
        `shouldEqual` from drawing "below" 4224 7168
      hangsByLeg settings.textGap drawing "just" "below"
        `shouldEqual` true
      hangsFromJunction drawing "just" "below" `shouldEqual` false
    outcome, _ → unexpected outcome
  where
  settings = referenceSettings unit

-- | "By" has the same advance as "in", so ruling 6 gives step 84.
-- | The leg of "right" leaves at step 13, at height 728, and its
-- | 4800-unit word starts at q = 1109 from the leg corner. Its slant
-- | reaches ceil((1109 + 4800 + 0.46 × 1120) / 65) = 99 steps.
-- | The slant's bounds reach 728 + 99 × 56 + 38 = 6310, below the
-- | word's box (728 + 860 + ceil((4800 × 56 + 320 × 33) / 65) + 2).
-- | With "only" modifying the whole phrase, the object's top edge
-- | must be 100 below those bounds. Thus 56n - 37.5 ≥ 6410, first
-- | true at n = 116. At step 115 the gap is only 92.5.
clearsRight ∷ Unit → Aff Unit
clearsRight _ = case drawn settings onlyRightByTheGate of
  Right [ drawing ] → do
    let actual = dropAtJunction drawing
    map belowRulingSix actual `shouldEqual` Just true
    actual `shouldEqual` Just (BigInt.fromInt (116 * 56))
  outcome → unexpected outcome
  where
  settings = referenceSettings unit
  belowRulingSix depth = depth > BigInt.fromInt (84 * 56)
  dropAtJunction drawing = do
    label ← labelNamed "by" drawing
    slant ← ownSlant settings.textGap drawing label
    junction ← horizontalStart drawing "by"
    pure (yOf junction - yOf slant.from)

onlyRightByTheGate ∷ Analysis
onlyRightByTheGate = analysisOf "We waited only right by the gate." [] clause
  where
  clause = clauseOf (phrase "We" []) (verb "waited" []) Nothing [ nearGate ]
  nearGate = onVerb (prepPhraseWith byWords (phrase "gate" [ the "the" ]))
  byWords =
    { preposition: "by"
    , ofPreposition: [ adverbPhrase "right" [] ]
    , ofPhrase: [ adverbPhrase "only" [] ]
    }

-- | The reference settings at 1600, made when a test runs.
referenceSettings ∷ Unit → Settings
referenceSettings _ = settingsAt (fromInt 1600)

-- | Fails, showing the primitives drawn, or why nothing was.
unexpected ∷ ∀ a. Show a ⇒ Either String a → Aff Unit
unexpected outcome = fail (show outcome)

present ∷ Drawing → Primitive → Boolean
present drawing primitive = Array.elem primitive drawing.primitives

-- | The point (x, y) from the attachment of the slant carrying the
-- | label, which starts (1187, 1644) after it.
from ∷ Drawing → String → Int → Int → Maybe Point
from drawing text x y = at <$> labelNamed text drawing
  where
  at label = fromStart x label.start y

-- | The point (x, y) from the attachment of a slant whose word starts at
-- | the point given, (1187, 1644) after the attachment.
fromStart ∷ Int → Point → Int → Point
fromStart x start y = displace start offset
  where
  offset = Offset { x: fromInt (x - 1187), y: fromInt (y - 1644) }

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
      { from: at 0 0, corner: at 2772 4704, to: at 14966 4704, stroke: light }
  , segment (at 2772 4704) (at 5577 9464)
  , slantedLabel "only" (at 3497 5564)
  , levelLabel "atmosphere" (at 4966 4516)
  ]
  where
  segment start end = SegmentPrimitive { from: start, to: end, stroke: light }

justWorked ∷ Strokes → (Int → Int → Point) → Array Primitive
justWorked { light } at =
  [ CornerPrimitive
      { from: at 0 0, corner: at 4224 7168, to: at 9824 7168, stroke: light }
  , segment (at 429 728) (at (-1545) 728)
  , segment (at (-1545) 728) (at 1260 5488)
  , slantedLabel "just" (at (-820) 1588)
  , levelLabel "Falls" (at 4624 6980)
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
-- | slant starts there whose word is the dependent, (725, 860) after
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
        && label.start == fromStart 1912 junction 2504
    )
  where
  startsAt junction segment = segment.from == junction
    && segment.to /= junction
    && isSlanted segment
