-- | G4d's shortcuts against the plain way (`Way`): the same steps; a
-- | bound never above the phrase's need; and work counted, never timed:
-- | hangings in a refused crossing (H09), joined modifiers laid out (C15).
module Test.Features.LayoutUnderWork (layoutUnderWorkSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram
  ( Branch(..)
  , Diagram
  , Divider(..)
  , Fork
  , Part(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, fromInt)
import Effect.Class (liftEffect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure (Ready, Way(..), ordinarily)
import Features.Layout.Lowering (Contained, Lowering(..))
import Features.Layout.ObjectCache (noObjects)
import Features.Layout.Style (Style)
import Features.Layout.UnderRaise (furtherAtLeast, furtherNeeded, movedAlong)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderFixtures
  ( countedDrawing
  , fixedStyle
  , phrase
  , phraseOn
  , planned
  , plannedToday
  , plannedWith
  , slant
  , slotWith
  , subjectLine
  )
import Test.UnderMeasures (countedHangs, countedMeasurings, plainly)

-- | How many steps the bound was checked at, how many of them it needed
-- | more than the phrase, and how many it would rule out.
type Bounded = { checked ∷ Int, over ∷ Int, ruling ∷ Int }

layoutUnderWorkSpec ∷ Spec Unit
layoutUnderWorkSpec = describe "G4d shortcuts" do
  it "chooses the same steps by the shortcuts as plainly" $ deferred \_ →
    map sameBothWays lines `shouldEqual` map (const (pure true)) lines
  -- 1008 checks (`bounded`): 630 would rule the step out, and none
  -- needs more than the phrase hung there.
  it "never needs more from what a phrase surely draws than from it"
    $ deferred \_ →
        map bounded (fixedStyle unit) `shouldEqual` pure
          { checked: 1008, over: 0, ruling: 630 }
  -- The bound on the line crossing fails 3:2, so "of war" is never hung
  -- and 51 words are measured, not 163 (`Features.Layout.UnderBound`);
  -- plainly, with no skip, it is hung at every free step, ten in all.
  it "counts the hangs where a refused crossing is skipped by its bound" do
    hangs ← liftEffect (countedHangs lineMeasure crossingRefused)
    plain ← liftEffect (countedHangs (plainly lineMeasure) crossingRefused)
    words ← liftEffect (countedDrawing crossingRefused)
    { refused: (==) <$> planned crossingRefused
        <*> plannedToday crossingRefused
    , hangs
    , plain
    , words
    }
      `shouldEqual`
        { refused: pure true
        , hangs: { outcome: "planned", calls: 0 }
        , plain: { outcome: "planned", calls: 10 }
        , words: { outcome: "drawn", calls: 51 }
        }
  -- The predicate, which holds joined modifiers, is measured once as
  -- usual, then again for each attempt's low and finished line, five
  -- times plainly; the attempt across dividers asks for it as the one
  -- within did, so by the shortcuts it is laid out three times.
  it "counts the times joined modifiers are laid out on a line" do
    shortcut ← liftEffect (countedMeasurings 1 lineMeasure joinedLine)
    plain ← liftEffect (countedMeasurings 1 (plainly lineMeasure) joinedLine)
    { shortcut, plain } `shouldEqual`
      { shortcut: { outcome: "planned", calls: 3 }
      , plain: { outcome: "planned", calls: 5 }
      }

-- | Whether the line's plan is the same by the shortcuts and plainly.
sameBothWays ∷ Diagram → Either String Boolean
sameBothWays diagram = (==) <$> planned diagram
  <*> plannedWith (plainly lineMeasure) (const []) diagram

-- | Lines whose phrases move within a stretch, across a divider, both,
-- | or neither, with joined modifiers or a compound predicate.
lines ∷ Array Diagram
lines =
  [ subjectLine (Plain (slotWith "s" pair)) verb
  , subjectLine (Plain (slotWith "s" (pair <> [ phrase "at" "zenith" ]))) verb
  , subjectLine (Plain (slotWith "s" [ phrase "of" "gunpowder" ]))
      [ Plain (slotWith "v" pair) ]
  , crossingRefused
  , joinedLine
  ]
  where
  verb = [ Plain (slotWith "v" []) ]

pair ∷ Array Branch
pair = [ phrase "in" "atmosphere", phrase "on" "y" ]

-- | As H09: a subject's phrase before a compound predicate, which it
-- | passes under only across the divider, a crossing the line refuses.
crossingRefused ∷ Diagram
crossingRefused = subjectLine
  (Plain (slotWith "history" [ slant "The", phraseOn "of" war ]))
  [ Forked predicate ]
  where
  war = slotWith "war" [ slant "the", slant "Trojan" ]

-- | "rests on the authority of Homer" and "forms the subject of the
-- | noblest poem of antiquity".
predicate ∷ Fork
predicate =
  { role: Primary
  , joinerRole: Connector
  , sides: Opening
  , first: { first: slotWith "rests" [ phraseOn "on" authority ], rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and"
      , conjunct:
          { first: slotWith "forms" []
          , rest: [ { divider: DirectObject Primary, slot: Plain subject } ]
          }
      }
  , correlative: Nothing
  , shared: []
  }
  where
  authority = slotWith "authority" [ slant "the", phrase "of" "Homer" ]
  subject = slotWith "subject" [ slant "the", phraseOn "of" poem ]
  poem = slotWith "poem"
    [ slant "the", slant "noblest", phrase "of" "antiquity" ]

-- | As C15: a predicate holding a phrase and joined modifiers after it.
joinedLine ∷ Diagram
joinedLine = subjectLine
  (Plain (slotWith "sort" [ slant "A", phrase "of" "gunpowder" ]))
  [ Plain (slotWith "used" [ phraseOn "at" period, joined ]) ]
  where
  period = slotWith "period" [ slant "an", slant "early" ]
  joined = Coordination
    { role: Secondary
    , joinerRole: Connector
    , first: phrase "in" "China"
    , rest: NonEmptyArray.singleton
        { joiner: "and", branch: phraseOn "in" parts }
    }
  parts = slotWith "parts" [ slant "other", phrase "of" "Asia" ]

-- | The bound checked for three phrases made ready at x = 0, each moved
-- | along the line by nothing or by 1600, at every fourth step from 60
-- | to 200, against three shapes to their right, by the part known
-- | whole and by the word and lines alone.
bounded ∷ Style → Bounded
bounded style = foldResults (Array.concat (map checkedFor cases))
  where
  cases = do
    ready ← readiesOf style
    along ← [ fromInt 0, fromInt 1600 ]
    step ← map (fromInt <<< (_ * 4)) (Array.range 15 50)
    pure { ready, along, step }
  checkedFor found = either (const [ failed ]) identity
    (checkedAt style found)
  failed = { checked: 1, over: 1, ruling: 0 }

-- | The bound at one step, against each shape to the right.
checkedAt
  ∷ Style
  → { ready ∷ Ready, along ∷ Units, step ∷ Units }
  → Either LayoutFailure (Array Bounded)
checkedAt style found = do
  hung ← lowerable.hang (Just (FromStep found.step)) noObjects
  whole ← lowerable.within (const false) found.step noObjects
  fixed ← lowerable.within (const true) found.step noObjects
  pure do
    right ← rightsOf style
    part ← Array.catMaybes [ whole.value, fixed.value ]
    pure (boundOf style right hung.value part)
  where
  lowerable = movedAlong Shortcuts found.along found.ready

-- | One check: whether the part needs more than the phrase, and whether
-- | it would rule the step out.
boundOf ∷ Style → Array Fragment → Fragment → Contained → Bounded
boundOf style right phrase part =
  { checked: 1
  , over: if least > needed then 1 else 0
  , ruling: if least > mempty then 1 else 0
  }
  where
  least = furtherAtLeast style right part
  needed = furtherNeeded style right phrase

foldResults ∷ Array Bounded → Bounded
foldResults = Array.foldl summed { checked: 0, over: 0, ruling: 0 }
  where
  summed so one =
    { checked: so.checked + one.checked
    , over: so.over + one.over
    , ruling: so.ruling + one.ruling
    }

-- | "of war", "in atmosphere" and "on authority of Homer", made ready
-- | where the line's measuring makes them ready.
readiesOf ∷ Style → Array Ready
readiesOf style = Array.concatMap readyAt
  [ { part: subjectPart, index: 0 }
  , { part: subjectPart, index: 1 }
  , { part: authorityPart, index: 0 }
  ]
  where
  measure = lineMeasure style Primary
  readyAt place = maybe [] (either (const []) pure)
    (measure.ready 0 place.part place.index origin)
  origin = Point { x: fromInt 0, y: fromInt 0 }
  subjectPart = Plain
    ( slotWith "s"
        [ phraseOn "of" (slotWith "war" [ slant "Trojan" ])
        , phrase "in" "atmosphere"
        ]
    )
  authorityPart = Plain
    ( slotWith "v"
        [ phraseOn "on" (slotWith "authority" [ phrase "of" "Homer" ]) ]
    )

-- | A predicate with a phrase and a modifier, measured on the line,
-- | moved right by 800, 3200 and 6400.
rightsOf ∷ Style → Array (Array Fragment)
rightsOf style = either (const []) placed
  ((lineMeasure style Primary).part ordinarily 1 standing)
  where
  standing = Plain (slotWith "v" [ phrase "on" "yonder", slant "q" ])
  placed measured = map (movedTo measured.fragment) [ 800, 3200, 6400 ]
  movedTo fragment by = [ shift (fromInt by) fragment ]
