-- | G4d ruling R35: three layers is the limit for a subject's phrase
-- | (`Features.Layout.UnderLayers`). A line whose subject's phrase has
-- | two phrases after it still crosses; with three it does not, plainly
-- | or by the shortcuts, and is drawn as the attempt within stretches
-- | leaves it. A third phrase counts among joined modifiers, in the
-- | subject's own slot and past an object's tick; a plain modifier and a
-- | phrase inside an object do not. A line whose subject has no phrase
-- | still crosses an object's tick with three after the first. Each
-- | line's control differs from it in that alone, and every line, kept
-- | or not, would cross by 3:2 alone. The fixed metric at 1600, and C15
-- | in EB Garamond.
module Test.Features.LayoutUnderLayers (layoutUnderLayersSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe, maybe)
import Data.Monoid (power)
import Domain.Diagram (Branch(..), Diagram(..), Part(..), Role(..), Slot)
import Domain.Geometry (Units, toBigInt)
import Effect.Class (liftEffect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Line (MeasurePart)
import Features.Layout.Style (Style)
import Features.Layout.UnderLine (crossesAt)
import Test.CorpusFiles (sharedCorpus)
import Test.Deferred (deferred)
import Test.Features.LayoutUnderBound (corpusDiagram, widthsIn)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderFixtures
  ( Plan
  , fixedStyle
  , phrase
  , phraseOn
  , plannedStyled
  , slant
  , slotWith
  , subjectLine
  , todayMeasure
  )
import Test.UnderMeasures (plainly)

-- | Of a line: whether its crossing line passes 3:2 against the line
-- | kept before crossing, and which of the two is drawn: "crossing",
-- | "kept" or "neither".
type Layered = { passes ∷ Boolean, drawn ∷ String }

layoutUnderLayersSpec ∷ Spec Unit
layoutUnderLayersSpec = describe "G4d three layers for a subject's phrase" do
  it "crosses with two phrases after a subject's phrase, not with three"
    $ deferred \_ →
        map
          ( \style →
              { two: layeredIn style (pastTick slanted)
              , three: layeredIn style (pastTick third)
              , threePlainly: layeredWith (plainly lineMeasure) style
                  (pastTick third)
              }
          )
          (fixedStyle unit)
          `shouldEqual` Right
            { two: Right crossed, three: Right kept, threePlainly: Right kept }
  it "counts a third phrase joined, in the subject's slot or past a tick"
    $ deferred \_ →
        map
          ( \style →
              { phrases: map (layeredIn style) (thirdsAs third)
              , modifiers: map (layeredIn style) (thirdsAs slanted)
              }
          )
          (fixedStyle unit)
          `shouldEqual` Right
            { phrases: Array.replicate 3 (Right kept)
            , modifiers: Array.replicate 3 (Right crossed)
            }
  it "does not count a phrase inside another's object" $ deferred \_ →
    map
      ( \style →
          { inside: layeredIn style (crossingLine [] [ onY ] [ atZByW ])
          , beside: layeredIn style (pastTick third)
          }
      )
      (fixedStyle unit)
      `shouldEqual` Right { inside: Right crossed, beside: Right kept }
  it "crosses an object's tick with three after where the subject has none"
    $ deferred \_ →
        map
          ( \style →
              { none: layeredIn style (verbLine [ slant "a" ])
              , subjects: layeredIn style (verbLine [ phrase "of" "u" ])
              }
          )
          (fixedStyle unit)
          `shouldEqual` Right { none: Right crossed, subjects: Right kept }
  -- "gunpowder" has "at an early period", "in China" and "in other parts"
  -- after it, and stays at today's step; with the last left out it
  -- passes under.
  it "keeps C15's 'gunpowder' level and passes 'period' under 'China'"
    $ deferred \_ → withGaramond (garamondSettings unit) \_ style → do
        corpus ← liftEffect sharedCorpus
        let c15 = corpusDiagram corpus "C15"
        { gunpowder: map2 (sameAt 0) (stepsIn style lineMeasure c15)
            (stepsIn style todayMeasure c15)
        , period: map2 (deeperAt 1) (stepsIn style lineMeasure c15)
            (stepsIn style todayMeasure c15)
        , twoAfter: map2 (deeperAt 0)
            (stepsIn style lineMeasure (lastConjunctLeft <$> c15))
            (stepsIn style todayMeasure (lastConjunctLeft <$> c15))
        }
          `shouldEqual`
            { gunpowder: Right true, period: Right true, twoAfter: Right true }

crossed ∷ Layered
crossed = { passes: true, drawn: "crossing" }

kept ∷ Layered
kept = { passes: true, drawn: "kept" }

-- | Of the line, as `Layered` says, in the style given.
layeredIn ∷ Style → Diagram → Either String Layered
layeredIn = layeredWith lineMeasure

-- | Of the line, as `Layered` says, drawn as the measuring given
-- | measures it, in the style given.
layeredWith
  ∷ (Style → Role → MeasurePart) → Style → Diagram → Either String Layered
layeredWith measuring style diagram = do
  widths ← widthsIn style diagram
  plan ← plannedStyled style measuring (const []) diagram
  pure
    { passes: maybe false (crossesAt widths.kept) widths.crossing
    , drawn: drawnAs widths.kept widths.crossing plan
    }

-- | Which line the plan draws: the crossing line, the line kept, or
-- | neither.
drawnAs ∷ Units → Maybe Units → Plan → String
drawnAs keptWidth crossing plan
  | map toBigInt crossing == pure plan.width = "crossing"
  | toBigInt keptWidth == plan.width = "kept"
  | otherwise = "neither"

-- | The line's junction steps, drawn as the measuring given measures it.
stepsIn
  ∷ Style
  → (Style → Role → MeasurePart)
  → Either String Diagram
  → Either String (Array Units)
stepsIn style measuring found = _.junctions <$>
  (found >>= plannedStyled style measuring (const []))

-- | Whether the steps at the index are the same.
sameAt ∷ Int → Array Units → Array Units → Boolean
sameAt index found today = Array.index found index == Array.index today index

-- | Whether the step at the index is deeper than today's.
deeperAt ∷ Int → Array Units → Array Units → Boolean
deeperAt index found today = Array.index found index > Array.index today index

map2
  ∷ ∀ a b c. (a → b → c) → Either String a → Either String b → Either String c
map2 combined first second = combined <$> first <*> second

-- | "s" with "in" on a word of 16 x's and the later branches given,
-- | before "v" and "o" with the branches given.
crossingLine ∷ Array Branch → Array Branch → Array Branch → Diagram
crossingLine subjectLater verb object = subjectLine
  (Plain (slotWith "s" (Array.cons (phrase "in" (power "x" 16)) subjectLater)))
  [ Plain (slotWith "v" verb), Plain (slotWith "o" object) ]

-- | The line with "on y" and "at z" after "in", and the third branch
-- | given past the object's tick.
pastTick ∷ Branch → Diagram
pastTick branch = crossingLine [] [ onY ] [ atZ, branch ]

-- | The third branch given joined to "on y", in the subject's own slot
-- | after "in", and past the object's tick.
thirdsAs ∷ Branch → Array Diagram
thirdsAs branch =
  [ crossingLine [] [ joinedWith branch ] [ atZ ]
  , crossingLine [ branch ] [ onY ] [ atZ ]
  , pastTick branch
  ]

-- | "s" with the branches given, before "v" with "in" on a word of 16
-- | x's and "o" with "on y", "at z" and "by w".
verbLine ∷ Array Branch → Diagram
verbLine subject = subjectLine (Plain (slotWith "s" subject))
  [ Plain (slotWith "v" [ phrase "in" (power "x" 16) ])
  , Plain (slotWith "o" [ onY, atZ, third ])
  ]

onY ∷ Branch
onY = phrase "on" (power "y" 4)

atZ ∷ Branch
atZ = phrase "at" "z"

-- | "at z", "z" holding "by w".
atZByW ∷ Branch
atZByW = phraseOn "at" (slotWith "z" [ third ])

-- | The third phrase, "by w".
third ∷ Branch
third = phrase "by" "w"

-- | "by" as a plain modifier.
slanted ∷ Branch
slanted = slant "by"

-- | "on y" joined by "and" to the branch given.
joinedWith ∷ Branch → Branch
joinedWith branch = Coordination
  { role: Secondary
  , joinerRole: Connector
  , first: onY
  , rest: NonEmptyArray.singleton { joiner: "and", branch }
  }

-- | The diagram with each of its later parts' joined modifiers left as
-- | the first: C15 with "in China" alone.
lastConjunctLeft ∷ Diagram → Diagram
lastConjunctLeft (ClauseDiagram baseline) =
  ClauseDiagram baseline { rest = map leftFirst baseline.rest }
  where
  leftFirst continuation = continuation { slot = firstOnly continuation.slot }

-- | The part with each of its joined modifiers left as the first.
firstOnly ∷ Part → Part
firstOnly part = case part of
  Plain slot → Plain (firstsIn slot)
  Forked _ → part

-- | The slot with each of its joined modifiers left as the first.
firstsIn ∷ Slot → Slot
firstsIn slot = slot { branches = map firstJoined slot.branches }

-- | Joined modifiers' first, or the branch given.
firstJoined ∷ Branch → Branch
firstJoined branch = case branch of
  Coordination joined → joined.first
  _ → branch
