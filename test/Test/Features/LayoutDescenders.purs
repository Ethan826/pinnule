-- | Slants clear the descenders of the words on their line (P2-T04d
-- | rulings 3 to 5), with the fixed metric at 1600 and the reference
-- | settings: each code point advances 960, the heavy center gap is 225, the
-- | margin an em / 16 is 100, a plain slant is 75 wide and plain slants
-- | attach 1858 apart (ceil(1600 × 65 / 56)) from the padding of 400.
-- | A character given ink
-- | descends where the case says; every other has none. A slant at x
-- | reaches 75 × 56 / 130 left of x, so it clears a box ending
-- | at e along the level axis at whole x = e + 133.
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
        -- 3280: the slant at 400 is clear, the one at 2258 moves to 3280
        -- + 133 = 3413.
        map hangingXs (drawnWith gInk (subjectOf "xxg" two))
          `shouldEqual` Right [ whole 400, whole 3413 ]
  it "clears ink right of a glyph's advance, as Q's" $ deferred \_ →
    -- a's advance runs 3280 to 4240, and its ink 1500 on, to 4780. The
    -- third slant would move to 4240 + 133 to clear only the advance.
    -- The ink makes it move to 4780 + 133 = 4913.
    map hangingXs (drawnWith [ ink "a" 0 1500 ] (subjectOf "xxxa" three))
      `shouldEqual` Right [ whole 400, whole 2258, whole 4913 ]
  it "clears ink left of a glyph's origin, as j's" $ deferred \_ →
    -- a's advance runs 1360 to 2320, which the slant at 400 clears across
    -- itself; its ink starts 900 before its origin, at 460, which the
    -- slant does not clear. It moves to 1760 + 133 = 1893, and the next
    -- follows 1858 on.
    map hangingXs (drawnWith [ ink "a" (-900) 400 ] (subjectOf "xa" two))
      `shouldEqual` Right [ whole 1893, whole 3751 ]
  it "draws each case with no fault" $ deferred \_ → do
    faultsOf gInk (subjectOf "xxg" two) `shouldEqual` Right []
    faultsOf [ ink "a" 0 1500 ] (subjectOf "xxxa" three)
      `shouldEqual` Right []
    faultsOf [ ink "a" (-900) 400 ] (subjectOf "xa" two)
      `shouldEqual` Right []
  it "keeps the stretch when the moved slant stays within it"
    $ deferred \_ →
        -- "xxgx" and its padding run to 4640; the slant moved to 3413 and
        -- its padding end at 3813.
        map (stretchOf "xxgx") (drawnWith gInk (predicateOf "xxgx" two))
          `shouldEqual` Right (Just (whole 4640))
  it "grows the stretch by the padding past a slant moved beyond it"
    $ deferred \_ → do
        -- g's ink runs from 360 to 3360 under "xg", whose stretch ends at
        -- 2720: the slant at 400 moves to 3493, and the stretch ends at
        -- 3493 + 400 = 3893.
        map (stretchOf "xg") (drawnWith wide (predicateOf "xg" [ "m" ]))
          `shouldEqual` Right (Just (whole 3893))
        map (stretchOf "xg") (drawnWith [] (predicateOf "xg" [ "m" ]))
          `shouldEqual` Right (Just (whole 2720))
        faultsOf wide (predicateOf "xg" [ "m" ]) `shouldEqual` Right []
  it "keeps a shallow box an em / 16 below the slant's top, and no more"
    $ deferred \_ → do
        -- The cap reaches 75 × 33 / 130 above the line. A box 105
        -- deep ends at -120 and clears it by more than 100. At 106 the
        -- box ends at -119, so the stroke advances until its cap is
        -- 100 down the slant from (1360, -119). This takes
        -- ceil((33 × 1360 + 56 × (-119) + 65 × 100) / 33) = 1356.
        map hangingXs (drawnWith [ shallow 105 ] (subjectOf "a" [ "m" ]))
          `shouldEqual` Right [ whole 400 ]
        map hangingXs (drawnWith [ shallow 106 ] (subjectOf "a" [ "m" ]))
          `shouldEqual` Right [ whole 1356 ]
  where
  gInk = [ ink "g" 0 960 ]
  wide = [ ink "g" (-1000) 2000 ]
  shallow depth = Tuple "a" { left: 0, right: 960, depth }
  two = [ "m", "n" ]
  three = [ "m", "n", "o" ]
