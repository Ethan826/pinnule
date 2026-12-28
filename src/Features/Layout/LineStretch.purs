-- | Translate the measured contents of each stretch to the coordinate
-- | system of G2d's integer program, with the advance's start (or a
-- | fork's left anchor) at zero. The own width includes the padding,
-- | modifier insets, ports and compound apposition. All other gaps
-- | become pairwise lower bounds on the content and divider origins.
module Features.Layout.LineStretch
  ( StretchContent
  , DividerContent
  , FitPart
  , contentOf
  , clearances
  , clearancesWith
  , ordinaryFit
  , placedContent
  , movedGap
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Diagram (Divider(..), Role)
import Domain.Extent (extentOf, fit, merge)
import Domain.Fragment (Fragment, extentOfShapes, shift)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point(..)
  , Units
  , boxOf
  , boxWidth
  , fromBigInt
  , halfRoundedUp
  , minCorner
  , negateUnits
  , times
  , toBigInt
  )
import Domain.Optimization.LineWidths
  ( Stretch(..)
  , Clearance
  , Location(..)
  , Placement
  )
import Domain.Reserve (fitClear)
import Domain.Translation (translatedBox)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineDescenders (boxesOnLine)
import Features.Layout.LineMeasure (Gap, Measured)
import Features.Layout.RaisedFloor (raisedFloor)
import Features.Layout.SlotCenter (leadingInset, trailingInset)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, tallLetterOf)
import Features.Layout.TextBox (boxPolygon)
import JS.BigInt (BigInt)

type StretchContent = { part ∷ Measured, stretch ∷ Stretch }

type DividerContent = { divider ∷ Divider, fragment ∷ Fragment }

-- | The least distance a pair's fit and reservations need between the
-- | first and the last, given where each stands on the line, or none.
type FitPart = Location → Location → Fragment → Fragment → Maybe Units

type Side =
  { location ∷ Location
  , fragment ∷ Fragment
  , words ∷ Maybe Box
  , leaning ∷ Boolean
  }

-- | G2d ruling 9: the actual descender boxes participate in the bands
-- | along with every shape measured before.
contentOf
  ∷ Style → Role → Units → Int → Measured → Either LayoutFailure StretchContent
contentOf style role height index measured = do
  boxes ← boxesOnLine style role height measured.fragment.primitives
  pure (contentWith style index (withDescenders boxes))
  where
  withDescenders boxes = measured
    { fragment = measured.fragment
        { extent = merge measured.fragment.extent
            (extentOfShapes (settingsOf style).bandHeight boxes)
        , shapes = measured.fragment.shapes <> boxes
        }
    }

-- | All pairs in drawing order, including nonadjacent stretches and
-- | dividers. Kennedy's band fit, reservations and the raised floor
-- | each give a translation-invariant lower bound on the same distance.
clearances
  ∷ Style → Array StretchContent → Array DividerContent → Array Clearance
clearances style = clearancesWith (ordinaryFit style) style

-- | Kennedy's fit of the pair's occupied bands, with their rays and
-- | shelves (`Domain.Reserve`), an em / 16 apart.
ordinaryFit ∷ Style → FitPart
ordinaryFit style _ _ = fitClear (sixteenthOfEm (settingsOf style))

-- | `clearances`, with the fit and reservations of each pair given by
-- | the function, beside the raised floor and the word padding.
clearancesWith
  ∷ FitPart
  → Style
  → Array StretchContent
  → Array DividerContent
  → Array Clearance
clearancesWith fitPart style contents dividers =
  Array.concatMap fromSide indexed
  where
  contentSides = Array.mapWithIndex contentSide contents
  dividerSides = Array.mapWithIndex dividerSide dividers
  sides = Array.concat (Array.mapWithIndex interleaved contentSides)
  indexed = Array.mapWithIndex Tuple sides
  interleaved index side = Array.cons side
    (Array.fromFoldable (Array.index dividerSides index))
  fromSide (Tuple index side) = Array.mapMaybe
    (clearanceBetween style fitPart side)
    (Array.drop (index + 1) sides)

-- | Move the shape, its gaps, ports and pending anchors by its one
-- | distance, then give the stretch the endpoints found by the solve.
placedContent ∷ BigInt → Placement → StretchContent → Measured
placedContent start placement content =
  moved { fragment = fragment { anchors = anchors, bounds = bounds } }
  where
  moved = movedPart (fromBigInt (start + placement.offset)) content.part
  fragment = moved.fragment
  Point line = fragment.anchors.left
  left = Point { x: fromBigInt start, y: line.y }
  right = Point { x: fromBigInt (start + placement.width), y: line.y }
  anchors = fragment.anchors { left = left, right = right }
  bounds = fragment.bounds <> boxOf left right

movedGap ∷ Units → Gap → Gap
movedGap distance gap = { from: gap.from <> distance, to: gap.to <> distance }

contentWith ∷ Style → Int → Measured → StretchContent
contentWith style index measured = case measured.words of
  Just words → centeredContent style measured words
  Nothing → forkContent style index measured

centeredContent ∷ Style → Measured → Box → StretchContent
centeredContent style measured words =
  { part, stretch: Centered { span: toBigInt span, least: toBigInt least } }
  where
  part = movedPart (negateUnits (xOf (minCorner words))) measured
  span = boxWidth words
  least = ownWidth style part span

ownWidth ∷ Style → Measured → Units → Units
ownWidth style part span = max (span <> times 2 left)
  (times 2 rightWithFork <> negateUnits span <> fromBigInt (negate one))
  where
  anchors = part.fragment.anchors
  attachments = map xOf anchors.attachments
  padding = halfRoundedUp (tallLetterOf style)
  left = foldl max (max padding (negateUnits (xOf anchors.marked.first)))
    (map (leadingInset style <> _) (map negateUnits attachments))
  right = foldl max (max (span <> padding) (xOf anchors.marked.last))
    (map (_ <> trailingInset style) attachments)
  rightWithFork =
    if Array.null part.gaps then right
    else max right (xOf anchors.right)

forkContent ∷ Style → Int → Measured → StretchContent
forkContent style index measured =
  { part
  , stretch: Forked { stub, right, least: stub + right }
  }
  where
  part = movedPart (negateUnits (xOf measured.fragment.anchors.left)) measured
  stub = if index == 0 then zero else halfTall
  halfTall = toBigInt (halfRoundedUp (tallLetterOf style))
  right = toBigInt (xOf part.fragment.anchors.right)

contentSide ∷ Int → StretchContent → Side
contentSide index content =
  { location: Content index
  , fragment: content.part.fragment
  , words: content.part.words
  , leaning: false
  }

dividerSide ∷ Int → DividerContent → Side
dividerSide index content =
  { location: Boundary (index + 1)
  , fragment: content.fragment
  , words: Nothing
  , leaning: case content.divider of
      Complement _ → true
      _ → false
  }

clearanceBetween ∷ Style → FitPart → Side → Side → Maybe Clearance
clearanceBetween style fitPart first last =
  row <$> max fitted (max raised padded)
  where
  fitted = fitPart first.location last.location first.fragment
    last.fragment
  raised = raisedFloor style first.fragment last.fragment
  padded = wordClearance style first last
  row bound =
    { first: first.location, last: last.location, bound: toBigInt bound }

-- | Key p. 51 s. 7, G2d R15(3): keep half a tall letter between
-- | the advance and the leaning divider's stroke in their shared bands.
-- | Modifier shapes retain the em/16 fit above.
wordClearance ∷ Style → Side → Side → Maybe Units
wordClearance style first last = case first.leaning, last.leaning of
  _, true → first.words >>= before
  true, _ → last.words >>= after
  _, _ → Nothing
  where
  padding = halfRoundedUp (tallLetterOf style)
  extent = extentOf (settingsOf style).bandHeight <<< boxPolygon
  before words = fit padding (extent words) last.fragment.extent
  after words = fit padding first.fragment.extent (extent words)

movedPart ∷ Units → Measured → Measured
movedPart distance part = part
  { fragment = shift distance part.fragment
  , branches = map (shift distance) part.branches
  , gaps = map (movedGap distance) part.gaps
  , words = map (translatedBox (Offset { x: distance, y: mempty })) part.words
  }

xOf ∷ Point → Units
xOf (Point point) = point.x
