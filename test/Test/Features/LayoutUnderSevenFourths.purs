-- | G4e: a line crossing a divider is drawn only where the line kept
-- | would otherwise be more than 7/4 as long (owner's ruling 3, in place
-- | of G4d's 3/2), in EB Garamond. The subject's phrase stays level where
-- | the print keeps it level, C25 at 1.72 and H06 at 1.73, which 3/2
-- | would cross, and in C09 and H09; it passes under in C10, C14 and
-- | H10, at 1.81, 1.79 and 2.68. C15 stays level by its count of phrases
-- | alone (`Features.Layout.UnderLayers`): its widths reach 7/4. And in
-- | C15, with joined phrases traded up (`Features.Layout.CoordinationTrade`),
-- | the line "China" stands on ends left of "other"'s slant.
module Test.Features.LayoutUnderSevenFourths
  ( layoutUnderSevenFourthsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Domain.Diagram (Diagram)
import Domain.Geometry (Point(..), Units, toBigInt, fromInt)
import Domain.Primitive (Drawing, Label, Segment)
import Effect (Effect)
import Effect.Class (liftEffect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Style (Style)
import Features.Layout.UnderLine (crossesAt)
import JS.BigInt (BigInt)
import Test.CorpusFiles (CorpusFile, sharedCorpus)
import Test.Deferred (deferred)
import Test.DrawingShapes (labelOf, segmentsOf)
import Test.Features.LayoutUnderBound (corpusDiagram, heldOut, widthsIn)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (laidOut)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderFixtures (plannedStyled)

-- | Of a line: whether its widths reach 7/4, the crossing line against
-- | the line kept, and whether the line drawn is the crossing line.
type Choice = { reaches ∷ Boolean, crossed ∷ Boolean }

layoutUnderSevenFourthsSpec ∷ Spec Unit
layoutUnderSevenFourthsSpec = describe "G4e crossing at seven fourths" do
  it "keeps the subject's phrase level in C09, C25, H06 and H09"
    $ deferred \_ → withGaramond (garamondSettings unit) \_ style → do
        read ← liftEffect (sentences [ "C09", "C25", "H06", "H09" ])
        map (map _.crossed <<< choiceIn style) read
          `shouldEqual` Array.replicate 4 (Right false)
  it "passes it under in C10, C14 and H10" $ deferred \_ →
    withGaramond (garamondSettings unit) \_ style → do
      read ← liftEffect (sentences [ "C10", "C14", "H10" ])
      map (map _.crossed <<< choiceIn style) read
        `shouldEqual` Array.replicate 3 (Right true)
  -- The control: C15's widths would cross; its three phrases after the
  -- subject's keep it level.
  it "keeps C15 level by its count of phrases, its widths reaching 7/4"
    $ deferred \_ → withGaramond (garamondSettings unit) \_ style → do
        read ← liftEffect (sentences [ "C15" ])
        map (choiceIn style) read
          `shouldEqual` [ Right { reaches: true, crossed: false } ]
  it "ends the line under C15's 'China' left of 'other''s slant"
    $ deferred \_ → withGaramond (garamondSettings unit) \_ style → do
        read ← liftEffect (sentences [ "C15" ])
        map (\diagram → diagram >>= chinaBeforeOther style) read
          `shouldEqual` [ Right true ]
  -- Before G4e the lines under "China" and "period" lay 10601 and 13401
  -- below the sentence's line, "China" below "other".
  it "hangs C15's 'China' and 'period' less deep than before G4e"
    $ deferred \_ → withGaramond (garamondSettings unit) \_ style → do
        read ← liftEffect (sentences [ "C15" ])
        map (\diagram → diagram >>= shallowerThanBefore style) read
          `shouldEqual` [ Right { china: true, period: true } ]

-- | The first alternative's diagram of each sentence: from the Phase 2
-- | corpus, or, for an ID starting with H, from the held-out analyses.
sentences ∷ Array String → Effect (Array (Either String Diagram))
sentences ids = do
  corpus ← sharedCorpus
  traverse (sentenceIn corpus) ids

sentenceIn
  ∷ Array CorpusFile → String → Effect (Either String Diagram)
sentenceIn corpus id
  | Array.elem id heldOutIds = heldOut id
  | otherwise = pure (corpusDiagram corpus id)

heldOutIds ∷ Array String
heldOutIds = [ "H06", "H09", "H10" ]

-- | Of the line, as `Choice` says.
choiceIn ∷ Style → Either String Diagram → Either String Choice
choiceIn style read = do
  diagram ← read
  widths ← widthsIn style diagram
  plan ← plannedStyled style lineMeasure (const []) diagram
  pure
    { reaches: maybe false (crossesAt widths.kept) widths.crossing
    , crossed: map toBigInt widths.crossing == Just plan.width
    }

-- | Whether, in the drawing of the diagram, the level line under "China"
-- | ends left of the line "other"'s slant runs along, carried down to
-- | that level line's height.
chinaBeforeOther ∷ Style → Diagram → Either String Boolean
chinaBeforeOther style diagram = do
  drawing ← laidOut style diagram
  china ← found "the label China" (labelIn drawing "China")
  other ← found "the label other" (labelIn drawing "other")
  line ← found "China's line" (lineUnder drawing china)
  slant ← found "other's slant" (slantBeside drawing other)
  pure (endsBefore (rightEnd line) (heightOf line) slant)

-- | Whether the level lines under "China" and "period" lie less far down
-- | than before G4e.
shallowerThanBefore
  ∷ Style → Diagram → Either String { china ∷ Boolean, period ∷ Boolean }
shallowerThanBefore style diagram = do
  drawing ← laidOut style diagram
  china ← heightUnder drawing "China"
  period ← heightUnder drawing "period"
  pure { china: china < fromInt 10601, period: period < fromInt 13401 }

-- | The height of the level line under the label.
heightUnder ∷ Drawing → String → Either String Units
heightUnder drawing text = do
  label ← found ("the label " <> text) (labelIn drawing text)
  heightOf <$> found ("the line of " <> text) (lineUnder drawing label)

-- | The value, or a failure that names what is missing.
found ∷ ∀ a. String → Maybe a → Either String a
found name = maybe (Left ("no " <> name)) Right

labelIn ∷ Drawing → String → Maybe Label
labelIn drawing text = Array.find ((_ == text) <<< _.text)
  (Array.mapMaybe labelOf drawing.primitives)

-- | The level segment nearest below the label's baseline that runs under
-- | its start.
lineUnder ∷ Drawing → Label → Maybe Segment
lineUnder drawing label = Array.head (Array.sortWith depth under)
  where
  Point start = label.start
  under = Array.filter isUnder (segmentsIn drawing)
  isUnder segment = level segment && heightOf segment > start.y
    && leftEnd segment <= start.x
    && rightEnd segment >= start.x
  depth segment = heightOf segment

-- | The slanted segment that runs nearest the label's start on its
-- | lower left, among those whose height covers the start's.
slantBeside ∷ Drawing → Label → Maybe Segment
slantBeside drawing label = Array.head (Array.sortWith distance beside)
  where
  Point start = label.start
  beside = Array.filter isBeside (segmentsIn drawing)
  isBeside segment = not (level segment) && topOf segment <= start.y
    && bottomOf segment >= start.y
    && xAt segment start.y <= toBigInt start.x
  distance segment = toBigInt start.x - xAt segment start.y

segmentsIn ∷ Drawing → Array Segment
segmentsIn drawing = Array.concatMap segmentsOf drawing.primitives

-- | Whether a point at the x given and the height given lies left of the
-- | slant's line carried to that height.
endsBefore ∷ Units → Units → Segment → Boolean
endsBefore x y slant = toBigInt x < xAt slant y

-- | The x of the segment's line at the height given, rounded down.
xAt ∷ Segment → Units → BigInt
xAt segment y = x0 + div ((toBigInt y - y0) * (x1 - x0)) (y1 - y0)
  where
  Point from = segment.from
  Point to = segment.to
  x0 = toBigInt from.x
  y0 = toBigInt from.y
  x1 = toBigInt to.x
  y1 = toBigInt to.y

level ∷ Segment → Boolean
level segment = yOf segment.from == yOf segment.to

heightOf ∷ Segment → Units
heightOf segment = yOf segment.from

leftEnd ∷ Segment → Units
leftEnd segment = min (xOf segment.from) (xOf segment.to)

rightEnd ∷ Segment → Units
rightEnd segment = max (xOf segment.from) (xOf segment.to)

topOf ∷ Segment → Units
topOf segment = min (yOf segment.from) (yOf segment.to)

bottomOf ∷ Segment → Units
bottomOf segment = max (yOf segment.from) (yOf segment.to)

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y
