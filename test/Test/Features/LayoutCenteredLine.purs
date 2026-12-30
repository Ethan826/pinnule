-- | The level line itself supplies the stretch boundaries, independent
-- | of the measured fragments' original padding.
module Test.Features.LayoutCenteredLine (layoutCenteredLineSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..))
import Data.Ord (abs)
import Data.Traversable (traverse)
import Domain.Diagram
  ( Diagram(..)
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive (Drawing, Label, rightward)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Features.LayoutCenteredExtensions (centeredExtensionsSpec)
import Test.Features.LayoutCloseSpecs (layoutCloseSpecs)
import Test.Features.LayoutUnder (layoutUnderSpec)
import Test.Features.LayoutUnderCrossing (layoutUnderCrossingSpec)
import Test.Features.LayoutUnderObjects (layoutUnderObjectsSpec)
import Test.Features.LayoutUnderRules (layoutUnderRulesSpec)
import Test.Features.LayoutUnderWork (layoutUnderWorkSpec)
import Test.LayoutDiagrams
  ( clause
  , slotOf
  , isLevel
  , isUpright
  , isSlanted
  , segmentsOf
  , labelsOf
  )
import Test.LayoutFixtures (drawnDiagram, fixtureSettings)
import Test.Metrics (advanceIn, referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCenteredLineSpec ∷ Spec Unit
layoutCenteredLineSpec = do
  centeredLineSpec
  centeredExtensionsSpec
  layoutCloseSpecs
  layoutUnderSpec
  layoutUnderRulesSpec
  layoutUnderCrossingSpec
  layoutUnderObjectsSpec
  layoutUnderWorkSpec

centeredLineSpec ∷ Spec Unit
centeredLineSpec = describe "G2d centered line" do
  it "centers both level words between the ends and divider" $ deferred \_ → do
    map (namedErrors 400 [ "dogs", "run" ]) (drawing unit)
      `shouldEqual` pure (Just true)
  it "leaves at least half a tall letter beside each advance" $ deferred \_ → do
    map padding (drawing unit) `shouldEqual` pure (Just true)
  it "centers the modifier attachments with the owning word" $ deferred \_ → do
    map groupError (drawing unit) `shouldEqual` pure (Just true)
  it "grows a short word's stretch to its exact leading attachment inset"
    $ deferred \_ → do
        -- A 960-unit word and 1951-unit group give a first attachment
        -- 495 left of the word. The leading inset is 784, so the word
        -- distance is 1279 and the least stretch width is 3518.
        map shortGroupMeasures (drawnDiagram fixtureSettings shortGroup)
          `shouldEqual` pure (Just (map BigInt.fromInt [ 3518, 784, 783 ]))
  it "centers words on the dependent clause's own stretches" $ deferred \_ → do
    -- Secondary center gap: 400 − 75 + 38 = 363.
    map (namedErrors 363 [ "who", "sang" ])
      (drawnDiagram fixtureSettings withClause)
      `shouldEqual` pure (Just true)
  it "centers words on both conjuncts between the joiner and dividers"
    $ deferred \_ → do
        let drawn = drawnDiagram fixtureSettings withFork
        map (namedErrors 400 [ "see", "hear", "birds", "songs" ]) drawn
          `shouldEqual` pure (Just true)
        -- Each bare word keeps its half-tall-letter padding of 560.
        map firstInsets drawn `shouldEqual` pure
          (Just [ BigInt.fromInt 560, BigInt.fromInt 560 ])
  where
  drawing _ = drawnDiagram fixtureSettings
    (clause (slotOf "dogs" [ "little", "good" ]) (slotOf "run" []) [])

shortGroup ∷ Diagram
shortGroup = clause (slotOf "s" []) (slotOf "x" [ "m", "n" ]) []

shortGroupMeasures ∷ Drawing → Maybe (Array BigInt)
shortGroupMeasures drawing = do
  baseline ← Array.find isLevel segments
  divider ← Array.find isUpright segments
  first ← Array.head slants
  last ← Array.last slants
  pure
    [ xOf baseline.to - xOf divider.from
    , xOf first.from - xOf divider.from
    , xOf baseline.to - xOf last.from
    ]
  where
  segments = segmentsOf drawing
  slants = Array.filter isSlanted segments

withClause ∷ Diagram
withClause = clause subject (slotOf "runs" []) []
  where
  subject = (slotOf "dog" []) { clauses = [ relative ] }
  relative =
    { role: Secondary
    , first: Plain ((slotOf "who" []) { port = LineEnd })
    , rest:
        [ { divider: SubjectPredicate Secondary
          , slot: Plain (slotOf "sang" [])
          }
        ]
    }

withFork ∷ Diagram
withFork = ClauseDiagram
  { role: Primary
  , first: Plain (slotOf "We" [])
  , rest: [ { divider: SubjectPredicate Primary, slot: Forked fork } ]
  }
  where
  fork =
    { role: Primary
    , joinerRole: Connector
    , sides: Opening
    , first: conjunct "see" "birds"
    , rest: NonEmptyArray.singleton
        { joiner: "and", conjunct: conjunct "hear" "songs" }
    , correlative: Nothing
    , shared: []
    }
  conjunct verb object =
    { first: slotOf verb []
    , rest:
        [ { divider: DirectObject Primary, slot: Plain (slotOf object []) } ]
    }

-- | Read the stretch surrounding each named word from its own horizontal
-- | stroke and the upright dividers crossing the stroke's level.
namedErrors ∷ Int → Array String → Drawing → Maybe Boolean
namedErrors gap names drawing = map (Array.all (_ <= one))
  (traverse (namedError gap drawing) names)

namedError ∷ Int → Drawing → String → Maybe BigInt
namedError gap drawing name = map error (wordBounds gap drawing name)
  where
  error bound = abs (bound.start + bound.end - bound.left - bound.right)

firstInsets ∷ Drawing → Maybe (Array BigInt)
firstInsets drawing = traverse inset [ "see", "hear" ]
  where
  inset name = map (\bound → bound.right - bound.end)
    (wordBounds 400 drawing name)

wordBounds
  ∷ Int
  → Drawing
  → String
  → Maybe { left ∷ BigInt, right ∷ BigInt, start ∷ BigInt, end ∷ BigInt }
wordBounds gap drawing name = do
  label ← Array.find ((_ == name) <<< _.text) (labelsOf drawing)
  advance ← advanceIn referenceMetrics name
  let levelY = yOf label.start + BigInt.fromInt gap
  let start = xOf label.start
  let end = start + advance
  baseline ← Array.find (under levelY start) segments
  let dividers = map (xOf <<< _.from) (Array.filter (crosses levelY) segments)
  left ← maximum
    (Array.filter (_ <= start) (Array.cons (xOf baseline.from) dividers))
  right ← minimum
    (Array.filter (_ >= end) (Array.cons (xOf baseline.to) dividers))
  pure { start, end, left, right }
  where
  segments = segmentsOf drawing
  under height start segment = isLevel segment && yOf segment.from == height
    && xOf segment.from <= start
    && start <= xOf segment.to
  crosses height segment = isUpright segment
    && min (yOf segment.from) (yOf segment.to) <= height
    && max (yOf segment.from) (yOf segment.to) >= height

padding ∷ Drawing → Maybe Boolean
padding drawing = do
  stretches ← boundsOf drawing
  labels ← levelWords drawing
  advance ← advanceIn referenceMetrics labels.first.text
  lastAdvance ← advanceIn referenceMetrics labels.last.text
  pure
    ( Array.all (_ >= BigInt.fromInt 560)
        [ xOf labels.first.start - stretches.left
        , stretches.divider - xOf labels.first.start - advance
        , xOf labels.last.start - stretches.divider
        , stretches.right - xOf labels.last.start - lastAdvance
        ]
    )

groupError ∷ Drawing → Maybe Boolean
groupError drawing = do
  stretches ← boundsOf drawing
  labels ← levelWords drawing
  advance ← advanceIn referenceMetrics labels.first.text
  first ← Array.head slants
  last ← Array.last slants
  let leading = xOf first.from - stretches.left
  let trailing = stretches.divider - xOf last.from
  pure
    ( leading >= BigInt.fromInt 784 && trailing >= BigInt.fromInt 717
        && leading - trailing <= one
        && trailing - leading <= one
        -- Dogs advances 3840; the attachments are 1951 apart. The
        -- common alignment rounds (3840 - 1951)/2 up once, so the
        -- doubled attachment midpoint is exactly one unit right of
        -- the doubled word midpoint, regardless of the stretch parity.
        && xOf first.from + xOf last.from
          == xOf labels.first.start + xOf labels.first.start + advance + one
    )
  where
  slants = Array.filter isSlanted (segmentsOf drawing)

boundsOf ∷ Drawing → Maybe { left ∷ BigInt, divider ∷ BigInt, right ∷ BigInt }
boundsOf drawing = do
  baseline ← Array.find isLevel (segmentsOf drawing)
  divider ← Array.find isUpright (segmentsOf drawing)
  pure
    { left: xOf baseline.from
    , right: xOf baseline.to
    , divider: xOf divider.from
    }

levelWords ∷ Drawing → Maybe { first ∷ Label, last ∷ Label }
levelWords drawing = ado
  first ← Array.head labels
  last ← Array.last labels
  in { first, last }
  where
  labels = Array.filter ((_ == rightward) <<< _.direction) (labelsOf drawing)

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
