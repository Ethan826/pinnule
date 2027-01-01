-- | G4d: a bound from below on the finished width of the line whose
-- | phrases cross dividers (`Features.Layout.UnderLine`), found before
-- | that line is tried, from the parts as already measured: one solve,
-- | and no word or object measured again (G4d review 2, F1; ruling R30).
-- |
-- | The bound is the line solved under its own rows with each part that
-- | the crossing line may measure again standing as its words alone:
-- | their box kept, and as least width the words' width and half a tall
-- | letter on each side, which every slot's own width keeps
-- | (`Features.Layout.LineStretch`, `ownWidth`); its shapes, extent,
-- | rays, shelf and ports taken away, so that it occupies nothing. Those
-- | parts are every part holding a phrase that may move
-- | (`Features.Layout.UnderLow`, `placesOf`), and the first part where
-- | the close line may apply (`Features.Layout.CloseLine`). Every other
-- | part stands as it was measured, as it does in the crossing line.
-- |
-- | Taking only the moving phrases away would not do. A part measured
-- | again with a phrase hung lower places its later branches against
-- | that phrase as now hung, often nearer, which is how a phrase passing
-- | under shortens its stretch; and the close line measures its first
-- | part again with its last word started lower. So the other branches'
-- | places along the word, the anchors and the part's own width may all
-- | be less in the crossing line than as measured; only the words' text
-- | and box, and so the least width above, are the same in every
-- | measuring. A part standing as its words alone keeps no more than
-- | that.
-- |
-- | The bound is never more than the crossing line's finished width,
-- | its close line tried. Each row of the line's integer program
-- | (`Domain.Optimization.LineWidths`) asks a least distance between two
-- | places: the fit of the pair's occupied bands, rays and shelves
-- | (`Domain.Reserve`), the raised floor
-- | (`Features.Layout.RaisedFloor`), the word padding beside a leaning
-- | divider, and a closing span's rows against its walls
-- | (`Features.Layout.ForkRows`); the close line replaces one fit with
-- | its own. A part that occupies nothing and has no port gives none of
-- | them but the word padding, which reads only the words' box, the same
-- | in every measuring. Every other pair is the same in both. So every
-- | placement of the crossing line, ordinary or close, meets the bound's
-- | rows and own widths, and the shortest of the bound's is no longer.
-- | Where even the bound fails 7:4 against the line kept so far, then,
-- | so would the crossing line: skipping it refuses only what 7:4 would
-- | (G4e; 3:2 before). The bound is only a width: `crossesAt`, in
-- | `Features.Layout.UnderLine`, is the one comparison, for the skip and
-- | the line's final choice alike.
-- | Where the bound has no solution, or a part is not a centered
-- | stretch, there is no bound, and the crossing line is tried.
module Features.Layout.UnderBound (crossingBound) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.Traversable (sequence)
import Domain.Extent (noExtent)
import Domain.Geometry (Units, halfRoundedUp, times, toBigInt)
import Domain.Optimization.LineWidths (Stretch(..))
import Features.Layout.CloseLine (closeMayApply)
import Features.Layout.LineMeasure (Measured)
import Features.Layout.LinePlacement (solvedWidth, solvedWith)
import Features.Layout.LineStretch (StretchContent)
import Features.Layout.Style (Style, tallLetterOf)
import Features.Layout.UnderLow (placesOf)
import Features.Layout.UnderSolve (Under, lineRows)
import JS.BigInt (BigInt)

-- | The bound on the finished width of the line crossing dividers, if
-- | the line solves with each part it may measure again as its words
-- | alone.
crossingBound ∷ Under → Maybe Units
crossingBound under = do
  contents ← sequence
    (Array.mapWithIndex boundContent under.ordinary.prepared.contents)
  solvedWidth <$> solvedWith (lineRows under) { contents, clauses: [] }
  where
  again = measuredAgain under
  boundContent index content
    | again index = wordsAlone under.line.style content
    | otherwise = Just content

-- | Whether the crossing line may measure the part at the index again:
-- | it holds a phrase that may move, or it is the first part and the
-- | close line may apply.
measuredAgain ∷ Under → Int → Boolean
measuredAgain under = holdsMoving
  where
  moving = map _.part (placesOf under.parts)
  closing = closeMayApply under.line
  holdsMoving index = Array.elem index moving || (index == 0 && closing)

-- | The part as its words alone, occupying nothing, its least width the
-- | words' and half a tall letter on each side; nothing for a fork.
wordsAlone ∷ Style → StretchContent → Maybe StretchContent
wordsAlone style content = case content.stretch of
  Centered shape → Just (centeredAlone style content shape.span)
  Forked _ → Nothing

-- | The part as its words alone, centered over the span given.
centeredAlone ∷ Style → StretchContent → BigInt → StretchContent
centeredAlone style content span =
  { part: unoccupied content.part
  , stretch: Centered { span, least: span + padded }
  }
  where
  padded = toBigInt (times 2 (halfRoundedUp (tallLetterOf style)))

-- | The part with its words' box and nothing it occupies or reserves.
unoccupied ∷ Measured → Measured
unoccupied part = part
  { fragment = part.fragment
      { shapes = []
      , extent = noExtent
      , rays = []
      , shelf = []
      , ports = []
      }
  , branches = []
  , gaps = []
  }
