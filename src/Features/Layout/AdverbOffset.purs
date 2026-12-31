-- | The least clear depth of a whole-phrase figure (G4a ruling 8).
-- | AdverbDepth bounds the lattice search; AdverbShelf and AdverbRuns
-- | identify blocked depths.
module Features.Layout.AdverbOffset (placedAdverb) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), isJust, maybe, maybe')
import Data.Traversable (traverse)
import Domain.Diagram (Branch)
import Domain.Fragment (Fragment, lower)
import Domain.Geometry (Point(..), Units, fromInt, negateUnits, times)
import Domain.Shear (fromUnits)
import Domain.Shelf (shelvesApart)
import Features.Layout.AdverbDepth (lastStep, searchDepth)
import Features.Layout.AdverbDescenders
  ( Shape
  , shapesAt
  , shapesClear
  , shapesOf
  , strokeShape
  )
import Features.Layout.AdverbPlacing
  ( depthStep
  , figureAt
  , firstDepth
  , measuredFigure
  )
import Features.Layout.AdverbRuns (blockedBefore)
import Features.Layout.AdverbShelf (shelfRuns)
import Features.Layout.Descenders (Forbidden, leastClear)
import Features.Layout.Failure (LayoutFailure, Unplaceable, unplaceable)
import Features.Layout.FigureFit (fitFigure, movedShapes)
import Features.Layout.Hanging (HangBranch)
import Features.Layout.Leg (Support(..))
import Features.Layout.ObjectCenter (centerableSlot)
import Features.Layout.PhraseLine (lineFragments, stepsFrom)
import Features.Layout.PhraseParts (Parts, PhraseAdverb, lineEnds, objectDrawn)
import Features.Layout.PrepositionWord (prepositionWord)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style
  ( Style
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  , textGapFor
  )

type Search =
  { style ∷ Style
  , parts ∷ Parts
  , names ∷ Unplaceable
  , fixed ∷ Array Shape
  , prepositionStroke ∷ Array Shape
  , initial ∷ Fragment
  , first ∷ Units
  , last ∷ Units
  , runs ∷ Array Forbidden
  }

placedAdverb
  ∷ HangBranch
  → Style
  → Parts
  → Unplaceable
  → Branch
  → Either LayoutFailure Parts
placedAdverb hang style parts names branch = do
  initial ← hang { attachment: figure.meeting, role, support: UnderLeg } branch
  search ← prepared style parts names initial
  finished search <$> searchFor search
  where
  role = parts.hanging.role
  figure = figureAt style role (junctionOf parts) (firstDepth style)

searchFor ∷ Search → Either LayoutFailure Parts
searchFor search =
  if leastClear mempty search.runs == mempty then firstCandidate unit
  else searchWith search search.runs
  where
  firstCandidate _ = do
    first ← checkedAt search initial
    maybe' (resume search initial) pure first
    where
    initial = atSteps search mempty

searchWith ∷ Search → Array Forbidden → Either LayoutFailure Parts
searchWith search runs = searchDepth (unplaceable search.names) search.last
  runs
  (checkedAt search <<< atSteps search)

resume ∷ Search → Parts → Unit → Either LayoutFailure Parts
resume search initial _ = do
  before ← maybe (pure (fromInt 1)) (blockedSteps search initial)
    initial.ofPhrase
  searchWith search
    (Array.cons { after: negateUnits (fromInt 1), before } search.runs)

blockedSteps ∷ Search → Parts → PhraseAdverb → Either LayoutFailure Units
blockedSteps search parts found
  | wordOnly parts = measuredRun search parts found
  | otherwise = pure (fromInt 1)

measuredRun ∷ Search → Parts → PhraseAdverb → Either LayoutFailure Units
measuredRun search parts found = do
  object ← shapesAt search.style (Just (objectBaseline search.style parts))
    (objectDrawn search.style parts)
  adverb ← shapesOf search.style found.adverb
  pure (blockedBefore search.style search.last found.figure object adverb)

-- | Only these objects have a depth-independent fit floor and move all
-- | their shapes together. Other objects keep the full lattice search.
wordOnly ∷ Parts → Boolean
wordOnly parts = isJust (centerableSlot parts.phrase)
  && Array.null parts.object.branches
  && Array.null fragment.anchors.attachments
  && Array.null fragment.rays
  && Array.null fragment.shelf
  where
  fragment = parts.object.fragment

prepared ∷ Style → Parts → Unplaceable → Fragment → Either LayoutFailure Search
prepared style parts names initial = do
  fixed ← fixedShapes style parts
  object ← shapesAt style (Just (objectBaseline style parts)) objectBase
  adverb ← shapesOf style initial
  pure
    { style
    , parts
    , names
    , fixed
    , prepositionStroke
    , initial
    , first: firstDepth style
    , last: lastOf
        ( fixed <> object <> adverb <> prepositionStroke <> initialShapes style
            parts
        )
    , runs
    }
  where
  objectBase = objectDrawn style parts
  runs = shelfRuns style (Array.concatMap _.shelf parts.ofPreposition.fragments)
    initial.shelf
  prepositionStroke = map strokeShape
    (Array.concatMap _.shapes (Array.take 1 lines))
  lines = lineFragments style parts.hanging.role (lineEnds style parts)
  lastOf shapes = foldl max (lastStep style (junctionOf parts) shapes)
    (map _.before (runs <> shelfRuns style objectBase.shelf initial.shelf))

initialShapes ∷ Style → Parts → Array Shape
initialShapes style parts = map strokeShape
  (first.upright.shapes <> first.rising.shapes <> parts.object.fragment.shapes)
  where
  first = figureAt style parts.hanging.role (junctionOf parts)
    (firstDepth style)

fixedShapes ∷ Style → Parts → Either LayoutFailure (Array Shape)
fixedShapes style parts = do
  wordShapes ← shapesOf style word
  dependents ← Array.concat <$> traverse (shapesOf style)
    parts.ofPreposition.fragments
  pure (wordShapes <> dependents)
  where
  word = prepositionWord style parts.hanging parts.phrase parts.size
    parts.steps

finished ∷ Search → Parts → Parts
finished search parts = parts { ofPhrase = map measured parts.ofPhrase }
  where
  measured found = found { figure = measuredFigure search.style found.figure }

atSteps ∷ Search → Units → Parts
atSteps search steps = search.parts
  { ofPhrase = Just { figure, adverb, objectMove: mempty } }
  where
  style = search.style
  parts = search.parts
  down = times depthStep steps
  figure = figureAt style parts.hanging.role (junctionOf parts)
    (search.first <> down)
  adverb = lower (settingsOf style).bandHeight down search.initial

checkedAt ∷ Search → Parts → Either LayoutFailure (Maybe Parts)
checkedAt search parts = maybe unchanged (fittedAt search parts) parts.ofPhrase
  where
  unchanged = pure (Just parts)

fittedAt ∷ Search → Parts → PhraseAdverb → Either LayoutFailure (Maybe Parts)
fittedAt search parts found = do
  object ← shapesAt style (Just (objectBaseline style parts)) placed
  let distance = fitFigure style found.figure object
  let fitted = parts { ofPhrase = Just (found { objectMove = distance }) }
  clear ← clears search fitted found (movedShapes distance object)
  pure (if clear then Just fitted else Nothing)
  where
  style = search.style
  placed = objectDrawn style parts

clears
  ∷ Search
  → Parts
  → PhraseAdverb
  → Array Shape
  → Either LayoutFailure Boolean
clears search parts found object = do
  adverb ← shapesOf style found.adverb
  let
    horizontal = horizontalShapes style parts
    upright = map strokeShape found.figure.upright.shapes
    rising = map strokeShape found.figure.rising.shapes
    afterJoin = Array.filter (not <<< ownSlant found) adverb
    clear = shapesClear style
    permanent = not
      ( clear upright (search.fixed <> horizontal <> afterJoin)
          && clear rising afterJoin
      )
    allClear = clear upright object
      && clear rising (search.fixed <> search.prepositionStroke <> object)
      && clear adverb
        (search.fixed <> search.prepositionStroke <> object <> horizontal)
      && shelfClear unit
  if permanent then Left (unplaceable search.names) else pure allClear
  where
  style = search.style
  gap = fromUnits (sixteenthOfEm (settingsOf style))
  shelfClear _ = Array.null found.adverb.shelf
    || shelvesApart gap found.adverb.shelf (objectDrawn style parts).shelf

horizontalShapes ∷ Style → Parts → Array Shape
horizontalShapes style parts = [ strokeShape (levelPolygon segment) ]
  where
  line = lineEnds style parts
  segment = { from: line.junction, to: line.end, stroke }
  stroke = strokeFor style parts.hanging.role

junctionOf ∷ Parts → Point
junctionOf parts = stepsFrom parts.hanging.attachment parts.steps

objectBaseline ∷ Style → Parts → Units
objectBaseline style parts = point.y <> negateUnits
  (textGapFor style parts.hanging.role)
  where
  Point point = junctionOf parts

-- | The figure joins the first stroke of the adverb at the meeting point.
ownSlant ∷ PhraseAdverb → Shape → Boolean
ownSlant found shape = Array.head found.adverb.shapes == Just shape.polygon
