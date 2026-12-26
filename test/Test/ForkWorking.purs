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
-- | - Every label's ink has height T = 1120 and descent
-- |   zero. Its far edge is 138 + 1120 from the joiner. The arm's normal
-- |   clearance gives d = ceil((42 × 1258 + 29 × 275) / 40) = 1521.
-- |   The gap needs 2880 + 2 × 1521 = 5922, on the even lattice and
-- |   below 7.4 T. Each arm runs 20 × 2961 / 21 = 2820 from its corner.
-- | - The joiner is at x = 0 on the opening side, and the apex is one
-- |   arm's run outside it. On the closing side the apex goes one arm's
-- |   run past the longest line. Only the subject has a closing joiner.
-- | - Along the clause, each fork preserves its 800-unit empty merged
-- |   segment and stands at least 560 from a preceding divider. An arm's
-- |   butt end
-- |   reaches 21 / 29 of half its width, rounded up to 28, beyond the
-- |   apex. The divider extends another 75 and keeps a hair of 100.
module Test.ForkWorking (C17, c17Worked) where

import Prelude

import Data.Foldable (foldl)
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
  predicate = openingFork { closing = farEdge [ "study", "recite" ] + armRun }
  object = openingFork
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
  { apex, joiner, closing: apex, depth, up: depth / 2 }
  where
  joiner = farEdge words
  apex = joiner + armRun

depth ∷ Int
depth = 42 * ceilingOver 42 (advance + 2 * cornerClearance)
  where
  cornerClearance = ceilingOver 40 (42 * (apart + 2 * padding) + 29 * 275)

openingFork ∷ Worked
openingFork =
  { apex: negate armRun
  , joiner: 0
  , closing: negate armRun
  , depth
  , up: depth / 2
  }

-- | The longest conjunct's line.
farEdge ∷ Array String → Int
farEdge words = foldl max 0 (map lineOf words)
  where
  lineOf word = 2 * padding + codePoint * String.length word

armRun ∷ Int
armRun = 20 * (depth / 42)

apart ∷ Int
apart = hair + halfJoiner

-- | How far a light arm's butt end reaches beyond its apex.
armReach ∷ Int
armReach = ceilingOver (2 * 29) (21 * 75)

advance ∷ Int
advance = codePoint * String.length "and"

codePoint ∷ Int
codePoint = 960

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

ceilingOver ∷ Int → Int → Int
ceilingOver divisor value = negate (floorOver divisor (negate value))

floorOver ∷ Int → Int → Int
floorOver divisor value = (value - mod value divisor) / divisor

big ∷ Int → BigInt
big = BigInt.fromInt
