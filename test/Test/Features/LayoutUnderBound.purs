-- | G4d's bound on the line crossing dividers (`Features.Layout.UnderBound`,
-- | ruling R30): never more than the crossing line's finished width, on
-- | generated lines and on the corpus lines that cross; the generated
-- | lines and H09 drawn as plainly, where no attempt is skipped; H09's
-- | hangs counted; and C10 and C14, where the bound passes, still
-- | crossing. The skip itself is counted on H09's stand-in
-- | (`Test.Features.LayoutUnderWork`).
module Test.Features.LayoutUnderBound
  ( Crossed
  , layoutUnderBoundSpec
  , widthsIn
  , corpusDiagram
  , crossedOf
  , heldOut
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), maybe)
import Data.Monoid (power)
import Data.String (joinWith)
import Domain.Diagram (Diagram(..), Part(..), Role)
import Domain.Geometry (Units, toBigInt)
import Effect (Effect)
import Effect.Class (liftEffect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Line (MeasurePart, lineUnderAt)
import Features.Layout.Style (Style)
import Features.Layout.UnderLine (Widths, crossesAt, crossingWidths)
import Features.Notation (diagrams)
import Features.Validate (ValidAnalysis)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Render (checkedAnalysis)
import Test.Counted (Counted, countedCalls)
import Test.CorpusFiles (CorpusFile, sharedCorpus)
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderFixtures
  ( Plan
  , fixedStyle
  , phrase
  , plannedStyled
  , slant
  , slotWith
  , subjectLine
  )
import Test.UnderMeasures (countingHangs, plainly)

-- | Of the lines given, how many failed to plan, how many have a line
-- | crossing dividers with a bound, how many such a line with none, and
-- | how many a bound more than the crossing line's width.
type Summary = { failed ∷ Int, bounded ∷ Int, unbounded ∷ Int, over ∷ Int }

-- | Of a line that crosses: whether the bound is no more than the
-- | crossing line's width, whether it passes 7:4, and whether the line
-- | drawn is the crossing line.
type Crossed = { below ∷ Boolean, passes ∷ Boolean, crossed ∷ Boolean }

layoutUnderBoundSpec ∷ Spec Unit
layoutUnderBoundSpec = describe "G4d the bound on crossing" do
  it "never bounds a generated line's crossing above its finished width"
    $ deferred \_ →
        map (summarized <<< widthsOfAll generated) (fixedStyle unit)
          `shouldEqual` Right { failed: 0, bounded: 20, unbounded: 0, over: 0 }
  it "draws each generated line as plainly, where no attempt is skipped"
    $ deferred \_ →
        map (differingIn generated) (fixedStyle unit) `shouldEqual` Right 0
  -- The bound leaves the phrase out. On H09 it passed 3:2, so that the
  -- crossing attempt was made and then refused; it fails 7:4 (G4e), so
  -- the attempt is skipped and its phrase never hung, where plainly "of
  -- the Trojan war" is hung 4 times: 41 before the steps passed over by
  -- the bands (ruling R32), each of which failed by the bands alone.
  it "bounds H09's crossing line below its width, and skips it"
    $ deferred \_ → withGaramond (garamondSettings unit) \_ style → do
        found ← liftEffect (heldOut "H09")
        hangs ← liftEffect (countedHangsIn style lineMeasure found)
        plain ← liftEffect (countedHangsIn style (plainly lineMeasure) found)
        { hangs
        , plain
        , refused: map boundRefuses (found >>= widthsIn style)
        , same: found >>= sameBothWays style
        }
          `shouldEqual`
            { hangs: { outcome: "planned", calls: 0 }
            , plain: { outcome: "planned", calls: 4 }
            , refused: Right (Just { below: true, refuses: true })
            , same: Right true
            }
  -- The line kept is 14185 wide, the bound 7586 and the crossing line
  -- 8325: the bound passes 7:4, so the attempt is made, and the crossing
  -- line, which would pass 3:2, is refused.
  it "bounds a line's crossing below its width, too low to skip it"
    $ deferred \_ →
        map (crossedOnLine tooLow) (fixedStyle unit)
          `shouldEqual` Right
            (Right { below: true, passes: true, crossed: false })
  it "lets C10 and C14 cross, their bound passing and below their width"
    $ deferred \_ → withGaramond (garamondSettings unit) \_ style → do
        corpus ← liftEffect sharedCorpus
        map (crossedIn style corpus) [ "C10", "C14" ]
          `shouldEqual` Array.replicate 2
            (Right { below: true, passes: true, crossed: true })

-- | Lines whose subject's phrase may cross the divider, or may not: with
-- | or without a modifier before it, its object short or long, before a
-- | verb with nothing, a phrase or a modifier, with or without an object
-- | holding a phrase.
generated ∷ Array Diagram
generated = do
  before ← [ [], [ slant "a" ] ]
  length ← [ 4, 16 ]
  verb ← [ [], [ phrase "on" "yonder" ], [ slant "q" ] ]
  object ← [ [], [ Plain (slotWith "o" [ phrase "at" "z" ]) ] ]
  pure (lineOf (before <> [ phrase "in" (power "x" length) ]) verb object)
  where
  lineOf subject verb object = subjectLine (Plain (slotWith "s" subject))
    (Array.cons (Plain (slotWith "v" verb)) object)

-- | "in xxxx" before "v" with "on y" and "o" with two modifiers.
tooLow ∷ Diagram
tooLow = subjectLine (Plain (slotWith "s" [ phrase "in" "xxxx" ]))
  [ Plain (slotWith "v" [ phrase "on" "y" ])
  , Plain (slotWith "o" [ slant "p", slant "q" ])
  ]

-- | The widths the tests read for each line, in the style given.
widthsOfAll ∷ Array Diagram → Style → Array (Either String Widths)
widthsOfAll lines style = map (widthsIn style) lines

-- | The widths the tests read for the clause's line, in the style given.
widthsIn ∷ Style → Diagram → Either String Widths
widthsIn style (ClauseDiagram baseline) = lmap show
  ( crossingWidths <<< _.under <$> lineUnderAt style baseline.role mempty
      false
      (const [])
      (lineMeasure style baseline.role)
      baseline.first
      baseline.rest
  )

-- | The lines' widths summed up.
summarized ∷ Array (Either String Widths) → Summary
summarized = Array.foldl added { failed: 0, bounded: 0, unbounded: 0, over: 0 }
  where
  added so found = either (const (so { failed = so.failed + 1 }))
    (addedWidths so)
    found

-- | The summary with one line's widths added.
addedWidths ∷ Summary → Widths → Summary
addedWidths so widths = case widths.bound, widths.crossing of
  Just bound, Just crossing → addedBounded so bound crossing
  Nothing, Just _ → addedUnbounded so
  _, Nothing → so

-- | The summary with a line with a bound and a crossing line added.
addedBounded ∷ Summary → Units → Units → Summary
addedBounded so bound crossing = so
  { bounded = so.bounded + 1, over = so.over + overBy }
  where
  overBy = if bound > crossing then 1 else 0

-- | The summary with a line with a crossing line and no bound added.
addedUnbounded ∷ Summary → Summary
addedUnbounded so = so { unbounded = so.unbounded + 1 }

-- | How many of the lines are planned otherwise by the shortcuts than
-- | plainly, in the style given.
differingIn ∷ Array Diagram → Style → Int
differingIn lines style = Array.length
  (Array.filter (_ /= Right true) (map (sameBothWays style) lines))

-- | Whether the line's plan is the same by the shortcuts and plainly.
sameBothWays ∷ Style → Diagram → Either String Boolean
sameBothWays style diagram = (==) <$> plannedIn lineMeasure
  <*> plannedIn (plainly lineMeasure)
  where
  plannedIn measuring = plannedStyled style measuring (const []) diagram

-- | Whether the bound is no more than the crossing line's width, and
-- | whether it already fails 7:4 against the line kept, if both are
-- | found.
boundRefuses ∷ Widths → Maybe { below ∷ Boolean, refuses ∷ Boolean }
boundRefuses widths = refusing <$> widths.bound <*> widths.crossing
  where
  refusing bound crossing =
    { below: bound <= crossing, refuses: not (crossesAt widths.kept bound) }

-- | Of the corpus line with the ID, as `Crossed` says.
crossedIn ∷ Style → Array CorpusFile → String → Either String Crossed
crossedIn style corpus id =
  corpusDiagram corpus id >>= flip crossedOnLine style

-- | Of the line, as `Crossed` says.
crossedOnLine ∷ Diagram → Style → Either String Crossed
crossedOnLine diagram style = do
  widths ← widthsIn style diagram
  plan ← plannedStyled style lineMeasure (const []) diagram
  pure (crossedOf widths plan)

-- | As `Crossed` says, from the widths and the plan drawn.
crossedOf ∷ Widths → Plan → Crossed
crossedOf widths plan =
  { below: maybe false identity ((<=) <$> widths.bound <*> widths.crossing)
  , passes: maybe false (crossesAt widths.kept) widths.bound
  , crossed: map toBigInt widths.crossing == Just plan.width
  }

-- | The first alternative of the corpus file with the ID.
corpusDiagram ∷ Array CorpusFile → String → Either String Diagram
corpusDiagram corpus id = maybe (Left ("no file " <> id))
  (firstOf <<< _.checked)
  (Array.find ((_ == id) <<< _.id) corpus)

-- | The first alternative of the held-out analysis with the ID.
heldOut ∷ String → Effect (Either String Diagram)
heldOut id = firstOf <<< checkedAnalysis <$> readTextFile UTF8 path
  where
  path = "docs/corpus/held-out/" <> id <> ".json"

-- | The first alternative's diagram of the analysis, if it is valid.
firstOf ∷ Either (Array String) ValidAnalysis → Either String Diagram
firstOf checked = NonEmptyArray.head <<< diagrams <$> lmap (joinWith "; ")
  checked

-- | The line planned in the style given, as the measuring given measures
-- | it, each hang of a phrase made ready to move counted.
countedHangsIn
  ∷ Style
  → (Style → Role → MeasurePart)
  → Either String Diagram
  → Effect Counted
countedHangsIn style measuring found = countedCalls outcomeOf
  where
  outcomeOf count = either identity (const "planned")
    (found >>= plannedStyled style (countingHangs count measuring) (const []))
