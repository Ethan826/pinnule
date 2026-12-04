-- | C05's phrases in EB Garamond (notation reference 2.8, P2-T03 ruling
-- | 3, owner ruling R6), read from the drawing's primitives alone: each
-- | phrase's object stands on a horizontal leaving its slant to the
-- | right; the slant ends at the junction, where the horizontal starts,
-- | and the two are drawn as one line turning there, a mitred corner,
-- | with no stroke running on past the junction; "of vibration" hangs
-- | from "rapidity"'s horizontal; and each junction is the first legal
-- | step at which every margin holds, which one step (3, 4) higher fails,
-- | each margin measured directly along the four axes layout draws on.
-- | "of the note" attaches on "pitch"'s slot's own stretch of line, not
-- | necessarily under the word, since its descender may move it past
-- | (owner ruling R1, P2-T04d).
module Test.Features.LayoutJunctions (layoutJunctionsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Traversable (traverse)
import Domain.Geometry (displace)
import Domain.Primitive (Drawing, Label, Primitive(..), Segment, threeFour)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutDiagrams (segmentsOf)
import Test.LayoutLegChecks (labelNamed, onSlotStretch, ownSlant)
import Test.Metrics (advanceIn)
import Test.Overlap (Polygon, strokeRectangle)
import Test.PhraseAnalyses (pitchOfTheNote)
import Test.PhraseChecks
  ( angleAllowanceOf
  , clearBy
  , horizontalOf
  , labelsNamed
  , movedLabel
  , movedSegment
  , objectOn
  , stepsAlong
  , textPolygon
  , xOf
  , yOf
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | What the margins at a junction are taken from.
type JunctionParts =
  { metrics ∷ TextMetrics
  , preposition ∷ Label
  , box ∷ Polygon
  , slant ∷ Segment
  , horizontal ∷ Segment
  , object ∷ Label
  }

layoutJunctionsSpec ∷ Spec Unit
layoutJunctionsSpec = describe "Features.Layout, C05's junctions" do
  it "draws C05's phrases on horizontals leaving their slants, nested"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          case drawnAll style pitchOfTheNote of
            Right [ drawing ] → do
              Array.sort (phrasesIn drawing)
                `shouldEqual` [ "of/note", "of/vibration", "upon/rapidity" ]
              turnsAtJunctions drawing `shouldEqual` [ true, true, true ]
              stubsPastJunctions drawing `shouldEqual` []
              map (startHeight drawing) [ "upon", "of" ]
                `shouldEqual` [ Just zero, Just zero ]
              attachedUnder metrics drawing "upon" "depends"
                `shouldEqual` Just true
              onSlotStretch (garamondSettings unit).textGap drawing "of"
                "pitch"
                `shouldEqual` true
              nestedUnder drawing "vibration" "rapidity" `shouldEqual` true
            outcome → unexpected outcome
  it "puts each C05 junction at the first legal step meeting every margin"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          case drawnAll style pitchOfTheNote of
            Right [ drawing ] → do
              junctionsOf metrics drawing
                `shouldEqual` Array.replicate 3 (Just [ true, false ])
            outcome → unexpected outcome

-- | Fails, showing the primitives drawn, or why nothing was.
unexpected ∷ ∀ a. Show a ⇒ Either String a → Aff Unit
unexpected outcome = fail (show outcome)

-- | The margins at and one step above the junction of "upon" and of each
-- | "of".
junctionsOf ∷ TextMetrics → Drawing → Array (Maybe (Array Boolean))
junctionsOf metrics drawing = map (junctionMargins metrics drawing) labels
  where
  labels = labelsNamed "upon" drawing <> labelsNamed "of" drawing

-- | "preposition/object" for each slanted label with a horizontal and an
-- | object standing on it.
phrasesIn ∷ Drawing → Array String
phrasesIn drawing = Array.mapMaybe phraseOf (slantedLabels drawing)
  where
  phraseOf label = do
    horizontal ← horizontalOf (garamondSettings unit).textGap drawing label
    object ← objectOn (garamondSettings unit).textGap drawing horizontal
    pure (label.text <> "/" <> object.text)

slantedLabels ∷ Drawing → Array Label
slantedLabels drawing = Array.filter slanted labels
  where
  labels = Array.concatMap labelOf drawing.primitives
  slanted label = label.direction == threeFour
  labelOf primitive = case primitive of
    LabelPrimitive label → [ label ]
    SegmentPrimitive _ → []
    CornerPrimitive _ → []

-- | For each phrase, whether its slant ends where its horizontal starts
-- | and the two are drawn as one corner, from the slant's start through
-- | the junction to the horizontal's end, in the slant's stroke.
turnsAtJunctions ∷ Drawing → Array Boolean
turnsAtJunctions drawing = Array.mapMaybe turns (slantedLabels drawing)
  where
  turns label = do
    horizontal ← horizontalOf (garamondSettings unit).textGap drawing label
    slant ← ownSlant (garamondSettings unit).textGap drawing label
    pure
      ( slant.to == horizontal.from
          && Array.elem (cornerOf slant horizontal) drawing.primitives
      )
  cornerOf slant horizontal = CornerPrimitive
    { from: slant.from
    , corner: slant.to
    , to: horizontal.to
    , stroke: slant.stroke
    }

-- | Every stroke along (3, 4) that starts at a phrase's junction: a slant
-- | running on past it.
stubsPastJunctions ∷ Drawing → Array Segment
stubsPastJunctions drawing = Array.filter fromJunction (segmentsOf drawing)
  where
  junctions = Array.mapMaybe junctionOf (slantedLabels drawing)
  junctionOf label =
    _.from <$> horizontalOf (garamondSettings unit).textGap drawing label
  fromJunction segment = Array.elem segment.from junctions
    && downTheSlant segment
  downTheSlant segment = slopes (xOf segment.to - xOf segment.from)
    (yOf segment.to - yOf segment.from)
  slopes x y = x > zero && BigInt.fromInt 4 * x == BigInt.fromInt 3 * y

-- | How far below the baseline the label's slant starts.
startHeight ∷ Drawing → String → Maybe BigInt
startHeight drawing text = do
  label ← labelNamed text drawing
  slant ← ownSlant (garamondSettings unit).textGap drawing label
  pure (yOf slant.from)

-- | Whether the phrase of the preposition given that leaves the baseline
-- | leaves it under the word given, between the start of its text and
-- | its end (P2-T03 review 5, F2): "upon" under "depends". "of" is held
-- | only to "pitch"'s slot's stretch (P2-T04d owner ruling R1).
attachedUnder ∷ TextMetrics → Drawing → String → String → Maybe Boolean
attachedUnder metrics drawing preposition word = do
  slant ← Array.find onBaseline
    (Array.mapMaybe (ownSlant gap drawing) (labelsNamed preposition drawing))
  under ← labelNamed word drawing
  advance ← advanceIn metrics word
  pure
    ( xOf under.start <= xOf slant.from
        && xOf slant.from <= xOf under.start + advance
    )
  where
  gap = (garamondSettings unit).textGap
  onBaseline slant = yOf slant.from == zero

-- | Whether the phrase whose object is `inner` hangs from the horizontal
-- | whose object is `outer`.
nestedUnder ∷ Drawing → String → String → Boolean
nestedUnder drawing inner outer = fromMaybe false do
  innerPhrase ← phraseWith drawing inner
  outerPhrase ← phraseWith drawing outer
  pure (hangsFrom innerPhrase.slant outerPhrase.horizontal)

-- | Whether the slant starts on the horizontal, between its ends.
hangsFrom ∷ Segment → Segment → Boolean
hangsFrom slant horizontal = yOf slant.from == yOf horizontal.from
  && xOf horizontal.from < xOf slant.from
  && xOf slant.from < xOf horizontal.to

-- | The slant and horizontal of the phrase whose object is the text.
phraseWith ∷ Drawing → String → Maybe DrawnPhrase
phraseWith drawing object = Array.find standsOn (phrasesOf drawing)
  where
  standsOn phrase = phrase.object == object

-- | A phrase as drawn: its object's text, its slant and its horizontal.
type DrawnPhrase = { object ∷ String, slant ∷ Segment, horizontal ∷ Segment }

-- | Every phrase drawn, found from each slanted label.
phrasesOf ∷ Drawing → Array DrawnPhrase
phrasesOf drawing = Array.mapMaybe drawnFrom (slantedLabels drawing)
  where
  gap = (garamondSettings unit).textGap
  drawnFrom label = do
    horizontal ← horizontalOf gap drawing label
    standing ← objectOn gap drawing horizontal
    slant ← ownSlant gap drawing label
    pure { object: standing.text, slant, horizontal }

-- | Whether every margin of ruling 3 holds at the junction drawn, and
-- | whether it holds one legal step, (3, 4), higher.
junctionMargins ∷ TextMetrics → Drawing → Label → Maybe (Array Boolean)
junctionMargins metrics drawing preposition = do
  slant ← ownSlant gap drawing preposition
  horizontal ← horizontalOf gap drawing preposition
  object ← objectOn gap drawing horizontal
  box ← textPolygon metrics preposition
  let parts = { metrics, preposition, box, slant, horizontal, object }
  traverse (marginsAt parts) [ 0, -1 ]
  where
  gap = (garamondSettings unit).textGap

-- | Whether the margins hold with the horizontal, the object and the
-- | slant's end moved `steps` steps along the slant: the whole slant as
-- | drawn, which ends at the junction.
marginsAt ∷ JunctionParts → Int → Maybe Boolean
marginsAt parts steps = ado
  line ← strokeRectangle (movedSegment offset parts.horizontal)
  words ← textPolygon parts.metrics (movedLabel offset parts.object)
  slant ← strokeRectangle drawnSlant
  in allClear parts { line, words, slant }
  where
  offset = stepsAlong steps
  drawnSlant = parts.slant { to = displace parts.slant.to offset }

-- | The preposition's box from the line and the words by em / 16 plus its
-- | angle allowance, and the slant from the words by em / 16.
allClear
  ∷ JunctionParts
  → { line ∷ Polygon, words ∷ Polygon, slant ∷ Polygon }
  → Boolean
allClear parts shapes = clearBy textMargin parts.box shapes.line
  && clearBy textMargin parts.box shapes.words
  && clearBy hair shapes.slant shapes.words
  where
  hair = BigInt.fromInt 100
  textMargin = hair + angleAllowanceOf parts.metrics parts.preposition
