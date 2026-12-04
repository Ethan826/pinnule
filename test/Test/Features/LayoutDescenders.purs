-- | Slants clear the descenders of the words on their line (P2-T04d
-- | rulings 3 to 5), with the fixed metric at 1600 and the reference
-- | settings: each code point advances 960, the text gap is 175, the
-- | margin an em / 16 is 100, a plain slant is 75 wide and plain slants
-- | attach 2000 apart from the padding of 400. A character given ink
-- | descends where the case says; every other has none. A slant at x
-- | reaches 30 left of x, its leftmost corner, so it clears a box ending
-- | at e along the level axis from x = e + 130.
module Test.Features.LayoutDescenders (layoutDescendersSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple(..))
import Domain.Geometry (fromInt)
import Features.Layout.Descenders (Forbidden, leastClear)
import Test.Deferred (deferred)
import Test.DescendersLayout
  ( drawnWith
  , faultsOf
  , hangingXs
  , ink
  , predicateOf
  , stretchOf
  , subjectOf
  , whole
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutDescendersSpec ∷ Spec Unit
layoutDescendersSpec = describe "Features.Layout, slants clear descenders" do
  searchSpec
  slotSpec

searchSpec ∷ Spec Unit
searchSpec = describe "the least clear position" do
  it "takes the least whole position at or above the floor in no interval"
    $ deferred \_ →
        -- Open intervals (-1, 2) and (4, 7) forbid 0, 1, 5 and 6.
        leastClear (fromInt 0) [ openInterval (-1) 2, openInterval 4 7 ]
          `shouldEqual` fromInt 2
  it "agrees with counting up from the floor, for every small case"
    $ deferred \_ →
        Array.filter disagrees smallCases `shouldEqual` []
  where
  disagrees small =
    leastClear (fromInt small.floor)
      (map forbiddenOf small.forbidden)
      /= fromInt (countedUp small)
  forbiddenOf interval = openInterval interval.after interval.before

-- | Every floor from -3 to 8 with two intervals, each of whose ends lie
-- | from -3 to 13 and whose length is 1 to 5.
smallCases
  ∷ Array { floor ∷ Int, forbidden ∷ Array { after ∷ Int, before ∷ Int } }
smallCases = do
  floor ← Array.range (-3) 8
  first ← intervals
  second ← intervals
  pure { floor, forbidden: [ first, second ] }
  where
  intervals = do
    after ← Array.range (-3) 8
    length ← Array.range 1 5
    pure { after, before: after + length }

-- | The first whole position from the floor that no interval holds,
-- | counted one at a time; the intervals end by 13, so 20 steps suffice.
countedUp
  ∷ { floor ∷ Int, forbidden ∷ Array { after ∷ Int, before ∷ Int } } → Int
countedUp small =
  fromMaybe small.floor (Array.find clear (map (_ + small.floor) steps))
  where
  steps = Array.range 0 20
  clear position = not (Array.any (holds position) small.forbidden)
  holds position interval =
    interval.after < position && position < interval.before

openInterval ∷ Int → Int → Forbidden
openInterval after before = { after: fromInt after, before: fromInt before }

slotSpec ∷ Spec Unit
slotSpec = describe "within a slot" do
  it "leaves a slant in place when the box lies wholly beyond it"
    $ deferred \_ →
        -- d's box, 3280 to 4240, lies far across the slant at 400.
        map hangingXs (drawnWith [ ink "d" 0 960 ] (subjectOf "xxxd" [ "m" ]))
          `shouldEqual` Right [ whole 400 ]
  it "moves the second slant, not only the first, past a g under it"
    $ deferred \_ →
        -- The words start at the padding, 400, so g's box runs 2320 to
        -- 3280: the slant at 400 is clear, the one at 2400 moves to 3280
        -- + 130 = 3410.
        map hangingXs (drawnWith gInk (subjectOf "xxg" two))
          `shouldEqual` Right [ whole 400, whole 3410 ]
  it "clears ink right of a glyph's advance, as Q's" $ deferred \_ →
    -- a's advance runs 3280 to 4240, and its ink 1500 on, to 4780. The
    -- third slant at 4400 clears the advance by 130 - 30 = 100, but not
    -- the ink, and moves to 4780 + 130 = 4910.
    map hangingXs (drawnWith [ ink "a" 0 1500 ] (subjectOf "xxxa" three))
      `shouldEqual` Right [ whole 400, whole 2400, whole 4910 ]
  it "clears ink left of a glyph's origin, as j's" $ deferred \_ →
    -- a's advance runs 1360 to 2320, which the slant at 400 clears across
    -- itself; its ink starts 900 before its origin, at 460, which the
    -- slant does not clear. It moves to 1760 + 130 = 1890, and the next
    -- follows 2000 on.
    map hangingXs (drawnWith [ ink "a" (-900) 400 ] (subjectOf "xa" two))
      `shouldEqual` Right [ whole 1890, whole 3890 ]
  it "draws each case with no fault" $ deferred \_ → do
    faultsOf gInk (subjectOf "xxg" two) `shouldEqual` Right []
    faultsOf [ ink "a" 0 1500 ] (subjectOf "xxxa" three)
      `shouldEqual` Right []
    faultsOf [ ink "a" (-900) 400 ] (subjectOf "xa" two)
      `shouldEqual` Right []
  it "keeps the stretch when the moved slant stays within it"
    $ deferred \_ →
        -- "xxgx" and its padding run to 4640; the slant moved to 3410 and
        -- its padding end at 3810.
        map (stretchOf "xxgx") (drawnWith gInk (predicateOf "xxgx" two))
          `shouldEqual` Right (Just (whole 4640))
  it "grows the stretch by the padding past a slant moved beyond it"
    $ deferred \_ → do
        -- g's ink runs from 360 to 3360 under "xg", whose stretch ends at
        -- 2720: the slant at 400 moves to 3490, and the stretch ends at
        -- 3490 + 400 = 3890.
        map (stretchOf "xg") (drawnWith wide (predicateOf "xg" [ "m" ]))
          `shouldEqual` Right (Just (whole 3890))
        map (stretchOf "xg") (drawnWith [] (predicateOf "xg" [ "m" ]))
          `shouldEqual` Right (Just (whole 2720))
        faultsOf wide (predicateOf "xg" [ "m" ]) `shouldEqual` Right []
  it "keeps a shallow box an em / 16 below the slant's top, and no more"
    $ deferred \_ → do
        -- The slant's top corner lies 3/10 × 75 = 22.5 above the line's
        -- center, the baseline 175 above it: a box 52 deep ends 100.5
        -- above the corner and leaves the slant at 400. One 53 deep ends
        -- 99.5 above it, at -122, and the slant moves on until its top end
        -- lies 100 down the slant from the box's far corner (1360, -122):
        -- 3 x ≥ 3 × 1360 + 4 × (-122) + 5 × 100, x = 1364, before the
        -- level axis would part them at 1490.
        map hangingXs (drawnWith [ shallow 52 ] (subjectOf "a" [ "m" ]))
          `shouldEqual` Right [ whole 400 ]
        map hangingXs (drawnWith [ shallow 53 ] (subjectOf "a" [ "m" ]))
          `shouldEqual` Right [ whole 1364 ]
  where
  gInk = [ ink "g" 0 960 ]
  wide = [ ink "g" (-1000) 2000 ]
  shallow depth = Tuple "a" { left: 0, right: 960, depth }
  two = [ "m", "n" ]
  three = [ "m", "n", "o" ]
