-- | Extents in Kennedy's sense ("Drawing Trees", Journal of Functional
-- | Programming 6(3), 1996): what a piece of a drawing occupies, as one
-- | x-interval per horizontal band of fixed height. Band j holds the y
-- | with j × height < y ≤ (j + 1) × height, so the baseline, y = 0, is
-- | in band -1, the lowest band above it.
-- |
-- | An item's interval in a band is the x-range of its convex polygon
-- | clipped to the band, computed exactly in tenths of a unit and rounded
-- | outward to whole units. `fit` and `merge` are Kennedy's: the least
-- | offset at which one extent clears another by a gap in every band both
-- | occupy, and the two joined band by band.
-- |
-- | A fragment's rays and shelf (`Domain.Shear`, P3-T02a) are never
-- | folded into these bands: `Domain.Reserve` compares them beside the
-- | fit. Every placement in `Features.Layout` that puts one fragment
-- | against another, with its rule for rays and the shelf (ruling 3;
-- | review 1, F1 and F2; a move along (3, 4) leaves u as it was, so no
-- | depth taken that way clears a ray). Each rule but a bare `fitClear`
-- | has its test in `Test.Features.LayoutReserved*`; `fitClear`'s are in
-- | `Test.Domain.Reserve`:
-- |
-- | - `Hanging`, `Leg`: each leg below the dependents before it, the
-- |   first ahead of the principal's word. Down the principal: a ray
-- |   crossed is refused (`reservedCrossed`); shelves carried up.
-- | - `Coordination`, `Lowering`, `PhraseObject` (`stepsBeneath`): a
-- |   phrase's object hung beneath everything to its right. Down its
-- |   slant: refused as for legs.
-- | - `CoordinationRow`: `placedBefore` fits rays and the shelf
-- |   (`fitClear`). `gapAtLeast`'s `fitMoved` and `fit` place nothing:
-- |   they bound below the gap a fragment holding the part takes, and
-- |   `fitClear` takes at least what `fit` does, so rays only widen it.
-- | - `Attachments`, `Descenders`: a plain slant a spacing after the one
-- |   before, past the descenders, or by `fit` once nested. Along the
-- |   line: rays and the shelf are fitted at every branch (`fitClear`).
-- | - `Junction`, `JunctionSearch`, `PhraseParts`: the object moved down
-- |   the slant to the junction's step, found by clearance alone. Drawn
-- |   with the slant, the preposition and its adverbs, a ray crossed is
-- |   refused (`drawn`); the object's shift right is `fitClear` of its
-- |   branches after all that hangs from the slant (`objectShift`).
-- | - `AdverbPlacing`, `AdverbOffset`: the first adverb of a phrase m
-- |   steps off its slant, by clearance and its shelf apart from its
-- |   preposition's adverbs' (`AdverbShelf`); a ray crossed is refused.
-- | - `ForkStack`, `ForkHeights`: each conjunct below the merge of those
-- |   above (`fitBelow` over columns), the floor and the lattice; then
-- |   moved on down until no shape or ray of it meets a ray above, nor a
-- |   shape above one of its, strips included (`Domain.ReserveBelow`).
-- | - `ForkDraw` (`bodyOf`; review 2, N2): arms, lines, joiner and labels
-- |   drawn where the frame puts them; one meeting a conjunct's ray is
-- |   refused ("a fork's arms, joiner and labels").
-- | - `Fork`: the body after the shared modifiers, or they after it, by
-- |   `fitClear`.
-- | - `Apposed`, `Parentheses`: ")" moved past the fork and the
-- |   appositive past the noun by `fitClear`; "(", which does not move,
-- |   refused if it meets a ray of the fork.
-- | - `SlotAppositive`: both fits of a simple appositive, `fitClear`.
-- | - `Line` (`Domain.Fragment.placement`): `fitClear`.
-- | - `Slot` (`plainOf`, `groupedOf`; N2): words and labels, placed by
-- |   descenders alone, refused across a branch's ray.
-- | - `Connector`: the clause at the drop clearing the level's rays
-- |   (`Domain.ReserveDrop`); its stroke refused across a ray of either,
-- |   or a shape but the lines its ends' rays carry (`ConnectorStroke`).
-- | - `TextBox`, `Branch`: boxes, and branches moved to their attachment
-- |   points; nothing placed against another fragment.
-- |
-- | Each other `overlayAll` join (N2) meets no ray it has not cleared.
-- | `Line`, `Apposed` (`placedAfter`): pieces at or past `fitClear`'s
-- | offset, whose bounds are all least offsets. `ForkMerged`: a stretch
-- | that draws and reserves nothing, with pieces `fitClear` placed.
-- | `Slant`: a slant and word with no rays. `Slot`'s words alone,
-- | `SlotGroup`, `SlotAppositive`: labels with no rays, or joins made
-- | only to measure, whose pieces `Slot` draws through its refusal.
-- | `Hanging`, `CoordinationDraw`, `PhraseParts`, `Apposed`, `ForkDraw`
-- | and `Slot` join by `overlayClear` (`Features.Layout.Reserved`).
-- |
-- | `merge` places nothing: it joins the extents of pieces already
-- | placed, and every caller keeps their rays and shelf beside the merge
-- | (`Domain.Reserve.sideOf`).
module Domain.Extent
  ( Interval
  , TenthPoint
  , Extent
  , noExtent
  , bandExtent
  , extentOf
  , bandsOf
  , shiftExtent
  , lowerBands
  , merge
  , fit
  , fitMoved
  , fitBelow
  , columnsOf
  ) where

import Prelude

import Data.Foldable (maximum, minimum)
import Data.FoldableWithIndex (foldMapWithIndex, foldlWithIndex)
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Clip (roundedDown, roundedUp, xsWithin)
import Domain.Geometry (Units, fromBigInt, negateUnits, toBigInt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | The least and greatest x something occupies in one band.
type Interval = { left ∷ Units, right ∷ Units }

-- | A point in tenths of a unit. A stroke along (3, 4) has corners half
-- | its width from its ends, at multiples of (-4, 3) / 10 of the width, so
-- | tenths hold every corner layout makes exactly.
type TenthPoint = { x ∷ BigInt, y ∷ BigInt }

-- | One interval per occupied band, keyed by the band's index, each with
-- | its left end at or before its right. Built by the functions below.
newtype Extent = Extent (Map BigInt Interval)

derive newtype instance Eq Extent

instance Show Extent where
  show extent = "(Extent " <> show (bandsOf extent) <> ")"

tenthsPerUnit ∷ BigInt
tenthsPerUnit = BigInt.fromInt 10

-- | The extent of nothing.
noExtent ∷ Extent
noExtent = Extent Map.empty

-- | One band occupied from one x to another, given in either order.
bandExtent ∷ BigInt → Units → Units → Extent
bandExtent band a b = Extent
  (Map.singleton band { left: min a b, right: max a b })

-- | The extent of a convex polygon, its vertices in order around it, in
-- | bands of the given height. A height of zero or less occupies nothing.
extentOf ∷ Units → Array TenthPoint → Extent
extentOf height polygon = Extent (fromMaybe Map.empty clipped)
  where
  tall = tenthsPerUnit * toBigInt height
  heights = map _.y polygon
  bandAt y = bandHolding tall y
  clipped = clipBands tall polygon <$> (bandAt <$> minimum heights)
    <*> (bandAt <$> maximum heights)

-- | Each occupied band, lowest index first.
bandsOf ∷ Extent → Array { band ∷ BigInt, interval ∷ Interval }
bandsOf (Extent bands) = foldMapWithIndex entry bands
  where
  entry band interval = [ { band, interval } ]

-- | The extent moved along x.
shiftExtent ∷ Units → Extent → Extent
shiftExtent amount (Extent bands) = Extent (map moved bands)
  where
  moved interval =
    { left: interval.left <> amount, right: interval.right <> amount }

-- | The extent of a drawing lowered by a whole number of bands: band j's
-- | interval becomes band j + count's. Band j holds the y with
-- | j × height < y ≤ (j + 1) × height, so a shape lowered count × height
-- | occupies band j + count over the x-range it occupied in band j.
lowerBands ∷ BigInt → Extent → Extent
lowerBands count (Extent bands) = Extent
  (foldlWithIndex renumbered Map.empty bands)
  where
  renumbered band found interval = Map.insert (band + count) interval found

-- | Two extents joined band by band: in a band both occupy, from the
-- | lesser left end to the greater right end. When the second has been
-- | placed by `fit`, this is Kennedy's merge, the first's left end and
-- | the second's right end.
merge ∷ Extent → Extent → Extent
merge (Extent first) (Extent second) = Extent
  (Map.unionWith hull first second)
  where
  hull a b = { left: min a.left b.left, right: max a.right b.right }

-- | Kennedy's fit: the least offset along x at which the second extent
-- | starts at least `gap` after the first ends in every band both occupy,
-- | or `Nothing` when they share no band.
fit ∷ Units → Extent → Extent → Maybe Units
fit gap (Extent first) (Extent second) = maximum
  (Map.intersectionWith needed first second)
  where
  needed before after = before.right <> gap <> negateUnits after.left

-- | `fit` of the first extent lowered `bands` whole bands and moved
-- | `along` units right, without building the moved extent: the same as
-- | `fit gap (shiftExtent along (lowerBands bands first)) second`.
fitMoved ∷ Units → BigInt → Units → Extent → Extent → Maybe Units
fitMoved gap bands along (Extent first) (Extent second) =
  foldlWithIndex larger Nothing first
  where
  larger band found interval =
    maybe found (largest found <<< neededBy interval)
      (Map.lookup (band + bands) second)
  neededBy before after =
    before.right <> along <> gap <> negateUnits after.left
  largest found needed = Just (maybe needed (max needed) found)

-- | Kennedy's fit on the transposed axis (P2-T04 ruling 6, the design's
-- | fork stacking): for extents whose bands are columns and whose
-- | intervals run down the page (`columnsOf`), the least downward offset
-- | at which the second lies at least `gap` below the first in every
-- | column both occupy, and never less than `floor`, the ordering floor.
-- | Given the merge of every conjunct placed so far, it is the fit
-- | against the accumulated extent, not against the one above alone.
fitBelow ∷ Units → Units → Extent → Extent → Units
fitBelow gap floor above below = maybe floor (max floor) (fit gap above below)

-- | The extent of a convex polygon in columns of the given width: its
-- | y-range in each, the polygon's extent with x and y exchanged.
columnsOf ∷ Units → Array TenthPoint → Extent
columnsOf width polygon = extentOf width (map transposed polygon)
  where
  transposed point = { x: point.y, y: point.x }

-- | The band holding y, for bands `tall` tenths high: the least j with
-- | y ≤ (j + 1) × tall, which is ceil(y / tall) - 1.
bandHolding ∷ BigInt → BigInt → BigInt
bandHolding tall y = negate (negate y / tall) - one

-- | The clipped interval of every band from `lowest` to `highest`, from
-- | the highest index down, so that each is added once.
clipBands ∷ BigInt → Array TenthPoint → BigInt → BigInt → Map BigInt Interval
clipBands tall polygon lowest highest = gather
  { band: highest, found: Map.empty }
  where
  gather { band, found }
    | tall <= zero || band < lowest = found
    | otherwise = gather (stepDown band found)
  stepDown band found = { band: band - one, found: withBand band found }
  withBand band found = maybe found (inserted band found)
    (clip tall polygon band)
  inserted band found interval = Map.insert band interval found

-- | The x-range of the polygon within the closed band, rounded outward:
-- | over the vertices inside it and the points where its edges cross the
-- | band's top and bottom. The polygon is convex, so these hold its least
-- | and greatest x there.
clip ∷ BigInt → Array TenthPoint → BigInt → Maybe Interval
clip tall polygon band = intervalOf
  <$> minimum (map (roundedDown tenthsPerUnit) crossings)
  <*> maximum (map (roundedUp tenthsPerUnit) crossings)
  where
  top = band * tall
  crossings = xsWithin top (top + tall) polygon
  intervalOf left right = { left: fromBigInt left, right: fromBigInt right }
