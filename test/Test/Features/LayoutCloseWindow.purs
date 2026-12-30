-- | The close line's numbers (G4c procedure steps 3 to 5), worked with
-- | the fixed metric at 1600 and the reference settings: a tall letter T
-- | of 1120, a heavy line's half stroke of 75 and a light one's of 38, and
-- | the subject divider's drop of ceil(0.65 × 1120) = 728 past the line's
-- | edge. The modifier slope runs 33, falls 56 and is 65 long.
module Test.Features.LayoutCloseWindow (layoutCloseWindowSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram (Divider(..), Role(..))
import Domain.Extent (noExtent)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import Domain.Optimization.LineWidths (Location(..), Stretch(..))
import Domain.Reserve (fitClear)
import Domain.Shear (Heading(..), fromUnits, rayFrom)
import Features.Layout.CloseWindow (Window, accepted, closeFit)
import Features.Layout.DividerStart (closeDistances, loweredStart)
import Features.Layout.Dividers (dividerFragment)
import Features.Layout.LineStretch (clearancesWith, ordinaryFit)
import Features.Layout.RaisedFloor (raisedFloor)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import JS.BigInt (BigInt)
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCloseWindowSpec ∷ Spec Unit
layoutCloseWindowSpec = describe "Features.Layout, the close line's window" do
  startSpec
  acceptedSpec
  fitSpec

startSpec ∷ Spec Unit
startSpec = describe "the lowered start" do
  it "lies 1512 along a heavy line's slant from its edge" $ deferred \_ →
    -- y = 75 + 728 = 803. (33 × 1344 + 56 × 803) / 65 - 75 × 65 / 56
    -- + 224 = (56 (12 × 33 × 1120 + 10 × 56 × 803) - 10 × 75 × 65²
    -- + 2 × 1120 × 65 × 56) / (10 × 65 × 56) = 55004050 / 36400, which
    -- is 1511.1, rounded up.
    map (flip loweredStart Primary) (fixedStyle unit) `shouldEqual` Right
      (fromInt 1512)
  it "lies 1523 along a light line's slant from its edge" $ deferred \_ →
    -- y = 38 + 728 = 766: (56 (443520 + 428960) - 10 × 38 × 4225
    -- + 8153600) / 36400 = 55406980 / 36400, 1522.2, rounded up.
    map (flip loweredStart Secondary) (fixedStyle unit) `shouldEqual` Right
      (fromInt 1523)
  it "lets the divider stand from 1064 to 1344 from the slant" $ deferred \_ →
    -- ceil(0.95 × 1120) = 1064 and floor(1.2 × 1120) = 1344.
    map closeDistances (fixedStyle unit) `shouldEqual` Right
      { least: fromInt 1064, most: fromInt 1344 }

acceptedSpec ∷ Spec Unit
acceptedSpec = describe "the check and the choice" do
  it "takes a shorter line with the divider in the window" $ deferred \_ →
    accepted window (outcome 1300 4999) `shouldEqual` true
  it "keeps the ordinary line when the widths are equal" $ deferred \_ →
    accepted window (outcome 1300 5000) `shouldEqual` false
  it "takes the divider at the greatest whole distance, 1344" $ deferred \_ →
    accepted window (outcome 1344 4999) `shouldEqual` true
  it "refuses the divider one unit further, at 1345" $ deferred \_ →
    accepted window (outcome 1345 4999) `shouldEqual` false
  it "refuses a divider solved into a forbidden interval" $ deferred \_ →
    accepted window (outcome 1150 4999) `shouldEqual` false
  it "takes a divider at a forbidden interval's end" $ deferred \_ →
    accepted window (outcome 1200 4999) `shouldEqual` true
  where
  outcome position width =
    { position: fromInt position
    , width: fromInt width
    , ordinary: fromInt 5000
    }

-- | A last attachment at 0, the window of the fixed metric, and one
-- | interval, 1101 to 1199, in which the divider is too near.
window ∷ Window
window =
  { attachment: mempty
  , forbidden: [ { after: fromInt 1100, before: fromInt 1200 } ]
  , least: fromInt 1064
  , most: fromInt 1344
  }

fitSpec ∷ Spec Unit
fitSpec = describe "the first pair's bound" do
  it "replaces Kennedy's fit with the window's least distance"
    $ deferred \_ →
        map bandReplaced (fixedStyle unit) `shouldEqual` Right
          { close: Just (fromInt 1064), ordinaryLarger: true }
  it "keeps the rays' part" $ deferred \_ →
    map (closeAgainst rayed) (fixedStyle unit) `shouldEqual` Right true
  it "keeps the shelves' part" $ deferred \_ →
    map (closeAgainst shelved) (fixedStyle unit) `shouldEqual` Right true
  it "keeps the raised floor" $ deferred \_ →
    map raisedKept (fixedStyle unit) `shouldEqual` Right true
  it "takes the raised floor past the close fit for the first pair"
    $ deferred \_ →
        map raisedBeyondFit (fixedStyle unit) `shouldEqual` Right
          { row: true, pastFit: true }
  it "leaves every other pair's fit alone" $ deferred \_ →
    map otherPairKept (fixedStyle unit) `shouldEqual` Right true

-- | A slot whose shapes reach 3000 along the line, 200 above and below
-- | it, which Kennedy's fit keeps the divider past, and the close bound
-- | does not.
bandReplaced
  ∷ Style → { close ∷ Maybe Units, ordinaryLarger ∷ Boolean }
bandReplaced style =
  { close: closeFit style window (Content 0) (Boundary 1) placed next
  , ordinaryLarger: ordinaryFit style (Content 0) (Boundary 1) placed next
      > Just (fromInt 1064)
  }
  where
  placed = boxFragment style 0 (-200) 3000 200
  next = subjectDivider style

-- | The first part and the next part keep Kennedy's fit.
otherPairKept ∷ Style → Boolean
otherPairKept style =
  closeFit style window (Content 0) (Content 1) placed next
    == ordinaryFit style (Content 0) (Content 1) placed next
  where
  placed = boxFragment style 0 (-200) 3000 200
  next = boxFragment style 0 (-200) 960 200

-- | The close bound beside a pair whose reservations need more than the
-- | window: exactly what the rays and shelves need, more than 1064.
closeAgainst
  ∷ (Style → { placed ∷ Fragment, next ∷ Fragment }) → Style → Boolean
closeAgainst pairOf style = bound == reserved && reserved > Just (fromInt 1064)
  where
  pair = pairOf style
  bound = closeFit style window (Content 0) (Boundary 1) pair.placed pair.next
  reserved = fitClear (fromInt 100) (pair.placed { extent = noExtent })
    pair.next

-- | A slot's shapes near the line, with an upward ray from 3000, 500
-- | below the line; the subject divider at x = 0.
rayed ∷ Style → { placed ∷ Fragment, next ∷ Fragment }
rayed style =
  { placed: (boxFragment style 0 0 500 300)
      { rays = [ rayFrom Upward (fromInt 75) (at 3000 500) ] }
  , next: subjectDivider style
  }

-- | Shelves of both sides, the slot's ending far right.
shelved ∷ Style → { placed ∷ Fragment, next ∷ Fragment }
shelved style =
  { placed: (boxFragment style 0 0 500 300) { shelf = [ shelf 0 4000 ] }
  , next: (subjectDivider style) { shelf = [ shelf 0 40 ] }
  }
  where
  shelf left right =
    { left: fromUnits (fromInt left)
    , right: fromUnits (fromInt right)
    , reach: fromUnits mempty
    }

-- | The row between the first part and the divider, the divider holding a
-- | raised port whose column needs more than the window, keeps it.
raisedKept ∷ Style → Boolean
raisedKept style = firstRow style pair == map toBigInt raised
  && raised > Just (fromInt 1064)
  where
  pair = raisedPair style
  raised = raisedFloor style pair.placed pair.next

-- | The row between the first part and the divider is the raised floor,
-- | which stands past the close fit, the window and its reservations, so
-- | the row would be shorter without it. A subject divider does not
-- | lean, so no word padding stands beside them.
raisedBeyondFit ∷ Style → { row ∷ Boolean, pastFit ∷ Boolean }
raisedBeyondFit style =
  { row: firstRow style pair == map toBigInt raised
  , pastFit: raised > closeFit style window (Content 0) (Boundary 1)
      pair.placed
      pair.next
  }
  where
  pair = raisedPair style
  raised = raisedFloor style pair.placed pair.next

-- | A slot reaching 1500 above the line, and the subject divider holding
-- | a raised port 800 above it.
raisedPair ∷ Style → { placed ∷ Fragment, next ∷ Fragment }
raisedPair style =
  { placed: boxFragment style 0 (-1500) 2500 300
  , next: (subjectDivider style) { ports = [ at 0 (-800) ] }
  }

-- | The bound of the row between the first part and the divider, on a
-- | line of the pair given and a second part.
firstRow ∷ Style → { placed ∷ Fragment, next ∷ Fragment } → Maybe BigInt
firstRow style pair = map _.bound (Array.find firstPair rows)
  where
  content fragment =
    { part: { fragment, gaps: [], words: Nothing, branches: [] }
    , stretch: Centered { span: toBigInt (fromInt 2500), least: zero }
    }
  rows = clearancesWith (closeFit style window) style
    [ content pair.placed, content (boxFragment style 0 (-100) 960 0) ]
    [ { divider: SubjectPredicate Primary, fragment: pair.next } ]
  firstPair row = case row.first, row.last of
    Content 0, Boundary 1 → true
    _, _ → false

subjectDivider ∷ Style → Fragment
subjectDivider style = dividerFragment style
  { divider: SubjectPredicate Primary, height: mempty, lineRole: Primary }

at ∷ Int → Int → Point
at x y = Point { x: fromInt x, y: fromInt y }

-- | The fixed metric at 1600 with the reference settings, built when
-- | called.
fixedStyle ∷ Unit → Either String Style
fixedStyle _ = lmap show
  ( mkStyle referenceMetrics (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )
