-- | C17's forks worked to the unit from the rules (P2-T04 review round 2,
-- | F3), for `Test.Features.LayoutForkWorked`, with the fixed metric at
-- | the reference settings: at 1600 a code point advances 960, the ascent
-- | is 1280 and the descent 320; a word's line is its advance and 400 of
-- | half a tall letter (560) at each end; the hair is an em / 16, 100;
-- | a Primary line is 150 wide, half 75, and a Connector 75, half 38.
-- |
-- | "James and John study and recite grammar and arithmetic." Each fork
-- | has two conjuncts and the label "and", 2880 long, between them.
-- |
-- | - The opening gaps need the label, a hair and half a line above and
-- |   below it, 3230. The words need the descent, a hair and ascent, 1700.
-- |   the last line stands the greater, rounded up onto the 4-unit
-- |   lattice, 3232 below the first, and the apex half that, rounded down
-- |   onto the lattice, 1616, below the first.
-- | - The closing subject's label ink has height T = 1120 and descent
-- |   zero. Its far edge is 138 + 1120 from the joiner. The arm's normal
-- |   clearance gives d = ceil((42 × 1258 + 29 × 275) / 40) = 1521.
-- |   The gap needs 2880 + 2 × 1521 = 5922, on the even lattice and
-- |   below 7.4 T. Each arm runs 20 × 2961 / 21 = 2820 from its corner.
-- | - The opening label is centered in its gap. Its box is its advance long and
-- |   its ascent and descent wide, a hair and half the joiner from the
-- |   joiner's center, which stands a hair and half the joiner beyond the
-- |   conjuncts' common edge: the longest line on a closing side, x = 0
-- |   on an opening one.
-- | - The apex stands as near the joiner as lets every label box lie a
-- |   hair and half a line beyond both arms, and no nearer than lets each
-- |   arm meet its line outside the joiner (`Features.Layout.ForkLabels`,
-- |   `apexBound`); the predicate's closing side, with no joiner, an
-- |   arm's run past its far edge.
-- | - Along the clause, each fork preserves its 800-unit empty merged
-- |   segment and stands at least 560 from a preceding divider. An arm's
-- |   butt end
-- |   reaches 4 / 5 of half its width, 60, past its apex, and a divider's
-- |   stroke half its width, 75, either side. Their clearance of 100
-- |   needs 235, within the empty segment or stub where present.
module Test.ForkWorking (C17, c17Worked) where

import Prelude

import Data.Foldable (foldl, minimum)
import Data.Maybe (fromMaybe)
import Data.String as String
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | Where C17's apexes, dividers and joiners stand.
type C17 =
  { subjectApex ∷ BigInt
  , subjectDivider ∷ BigInt
  , predicateOpening ∷ BigInt
  , predicateClosing ∷ BigInt
  , objectDivider ∷ BigInt
  , objectOpening ∷ BigInt
  , joiners ∷ Array { x ∷ BigInt, top ∷ BigInt, bottom ∷ BigInt }
  }

-- | C17's parts worked from the rules.
c17Worked ∷ C17
c17Worked =
  { subjectApex: zero
  , subjectDivider: big subjectDivider
  , predicateOpening: big predicateOpening
  , predicateClosing: big (predicateAt predicate.closing)
  , objectDivider: big objectDivider
  , objectOpening: big objectOpening
  , joiners:
      [ joinerAt subject (subject.joiner - subject.apex)
      , joinerAt predicate (predicateAt predicate.joiner)
      , joinerAt object (objectOpening + object.joiner - object.apex)
      ]
  }
  where
  subject = closingFork [ "James", "John" ]
  predicate = withClosing [ "study", "recite" ]
  object = openingFork [ "grammar", "arithmetic" ]
  subjectDivider = mergedLength
  predicateOpening = beforeApex subjectDivider
  predicateAt x = predicateOpening + x - predicate.apex
  objectDivider = afterApex (predicateAt predicate.closing)
  objectOpening = beforeApex objectDivider
  joinerAt fork x =
    { x: big x, top: big (negate fork.up), bottom: big (fork.depth - fork.up) }

-- | A divider an em / 16 after a closing apex's arms.
afterApex ∷ Int → Int
afterApex apex = apex + armReach + hair + halfLine

-- | The preceding stub and the fork's own merged segment.
beforeApex ∷ Int → Int
beforeApex divider = divider + padding + mergedLength

-- | A fork's apex, joiner and closing apex, its lines starting at x = 0.
type Worked = { apex ∷ Int, joiner ∷ Int, closing ∷ Int, depth ∷ Int, up ∷ Int }

closingFork ∷ Array String → Worked
closingFork words =
  { apex, joiner, closing: apex, depth: closingDepth, up: closingDepth / 2 }
  where
  joiner = farEdge words
  apex = joiner + 20 * (closingDepth / 42)

closingDepth ∷ Int
closingDepth = 42 * ceilingOver 42 (advance + 2 * cornerClearance)
  where
  cornerClearance = ceilingOver 40 (42 * (apart + 2 * padding) + 29 * 275)

openingFork ∷ Array String → Worked
openingFork _ = { apex, joiner, closing: apex, depth, up }
  where
  joiner = negate apart
  boxLeft = joiner - apart - labelWidth
  apex = min (joiner - armRun) (leftBound boxLeft)

withClosing ∷ Array String → Worked
withClosing words = (openingFork words) { closing = farEdge words + armRun }

-- | The longest conjunct's line.
farEdge ∷ Array String → Int
farEdge words = foldl max 0 (map lineOf words)
  where
  lineOf word = 2 * padding + codePoint * String.length word

-- | 8 x ≤ 8 e + 6 h − margin, the apex left of a box with left edge e.
leftBound ∷ Int → Int
leftBound edge = fromMaybe edge (minimum (map boundAt labelHeights))
  where
  boundAt height = floorOver eighths
    (eighths * edge + 6 * height - apexMargin)

-- | The label's top and bottom from the apex, each signed toward its
-- | arm: centered in the gap below the first line, `up` above the apex.
labelHeights ∷ Array Int
labelHeights = [ top, negate (top + advance) ]
  where
  top = negate up + halfLine + hair + (depth - room) / 2

room ∷ Int
room = advance + 2 * (hair + halfLine)

depth ∷ Int
depth = lattice * ceilingOver lattice (max room (descent + hair + ascent))

up ∷ Int
up = lattice * (depth / (2 * lattice))

armRun ∷ Int
armRun = 3 * (max up (depth - up) / 4)

apart ∷ Int
apart = hair + halfJoiner

labelWidth ∷ Int
labelWidth = ascent + descent

-- | The arm margin in eighths: 10 hairs and 5 line widths.
apexMargin ∷ Int
apexMargin = 10 * hair + 5 * (2 * halfLine)

-- | How far an arm's butt end reaches past its apex across: 4 / 5 of half
-- | its width.
armReach ∷ Int
armReach = 4 * halfLine / 5

advance ∷ Int
advance = codePoint * String.length "and"

codePoint ∷ Int
codePoint = 960

ascent ∷ Int
ascent = 1280

descent ∷ Int
descent = 320

padding ∷ Int
padding = 560

hair ∷ Int
hair = 100

halfLine ∷ Int
halfLine = 75

halfJoiner ∷ Int
halfJoiner = 38

mergedLength ∷ Int
mergedLength = 800

lattice ∷ Int
lattice = 4

eighths ∷ Int
eighths = 8

ceilingOver ∷ Int → Int → Int
ceilingOver divisor value = negate (floorOver divisor (negate value))

floorOver ∷ Int → Int → Int
floorOver divisor value = (value - mod value divisor) / divisor

big ∷ Int → BigInt
big = BigInt.fromInt
