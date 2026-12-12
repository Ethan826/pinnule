-- | Two regressions of the leg (P2-T02, review round 1): a dependent's
-- | slant and leg take its principal's role whatever role the diagram
-- | gives the dependent (ruling 3, F5), drawn through the public layout
-- | entry point; and the first leg clears the words on the line its
-- | principal hangs from as a slanted word does (T04b ruling 2, F4),
-- | at least max(hang gap, descent - text gap + em / 16) below the
-- | line's center, here in EB Garamond with the hang gap at 76, which
-- | `mkStyle` accepts and which leaves the descenders the deeper reach;
-- | and a second leg leaves its principal below the principal's word, as
-- | well as below the dependent before it, so it never crosses the word;
-- | and a leg under a leg, which carries no text, leaves by the hang gap
-- | alone (review round 2, F2); and a first leg that would not pass ahead
-- | of its principal's word leaves below it (review round 3, F1).
module Test.Features.LayoutLegRoles (layoutLegRolesSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Variant (Variant)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  )
import Domain.Geometry (fromInt)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics, mkLength, noLength)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , mkStyle
  , settingsAt
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CorpusAnalyses (stillMoreRapidly)
import Test.Deferred (deferred)
import Test.Features.LayoutLegRolesChecks
  ( faultsAndLegs
  , legHeightsAndFaults
  , legsAndLabels
  , legsClearOfLine
  , smallHangGap
  , widthOf
  )
import Test.GaramondLayout
  ( drawnAll
  , drawnWith
  , garamondSettings
  , withGaramond
  )
import Test.LayoutFixtures (drawnDiagram, fixtureSettings, laidOut)
import Test.Metrics (fixedMetrics)
import Test.LayoutLegChecks (labelNamed, levelLegs, ownSlant)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutLegRolesSpec ∷ Spec Unit
layoutLegRolesSpec = describe "Features.Layout, a leg's role and depth" do
  it "draws a Secondary dependent of a Primary principal as Primary"
    $ deferred \_ →
        map widthsOf
          (drawnDiagram (referenceSettings unit) (mixed Primary Secondary))
          `shouldEqual` Right
            { legs: [ heavy, heavy ], very: Just heavy, still: Just heavy }
  it "draws a Primary dependent of a Secondary principal as Secondary"
    $ deferred \_ →
        map widthsOf
          (drawnDiagram (referenceSettings unit) (mixed Secondary Primary))
          `shouldEqual` Right
            { legs: [ light, light ], very: Just light, still: Just light }
  it "keeps the first leg clear of the line's words at a small hang gap"
    $ deferred \_ →
        withGaramond (smallHangGap unit) \metrics style →
          map (legsClearOfLine metrics)
            (drawnWith style (subjectWith [ quietlyVery ]))
            `shouldEqual` Right { faults: [], clear: [ true ] }
  -- "more" hangs from the first leg, which carries no text, so its leg
  -- leaves at the least t with 8 t ≥ 2 × 76 + 75, t = 29, 4 × 29 = 116
  -- below the first leg at y = 440: y = 556. Only the first leg, under
  -- the labeled line, keeps the descenders' reach.
  it "hangs a leg under a leg by the hang gap alone (C03, hang gap 76)"
    $ deferred \_ →
        withGaramond (smallHangGap unit) \metrics style →
          map (map (legHeightsAndFaults metrics))
            (drawnAll style stillMoreRapidly)
            `shouldEqual` Right
              [ { heights: [ BigInt.fromInt 440, BigInt.fromInt 556 ]
                , faults: []
                }
              ]
  -- The reviewer's style (round 3, F1): the fixed metric with an ascent
  -- of 5, text and hang gaps 76. The word starts a = 99 steps down;
  -- a leg 105 steps down (y = 420) is not 25 t + 2 × 150 + 5 × (100
  -- + 2) ≤ 25 a ahead of it, so it leaves below the word's box, whose
  -- foot is 5,918: 8 t ≥ 2 (5,918 + 100) + 150, t = 1,524, y = 6,096.
  it "leaves a first leg below its principal's word when not ahead of it"
    $ deferred \_ →
        map (legHeightsAndFaults shortAscent <<< legsAndLabels)
          (drawnShortAscent (subjectWith [ quietlyPrimary ]))
          `shouldEqual` Right
            { heights: [ BigInt.fromInt 6096 ], faults: [] }
  it "leaves a second leg below its principal's word, not through it"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          map (faultsAndLegs metrics)
            (drawnWith style (subjectWith [ extraordinarily ]))
            `shouldEqual` Right { faults: [], legs: 2 }
  where
  extraordinarily = Slant
    { role: Secondary
    , word: "extraordinarily"
    , dependents:
        [ Slant { role: Secondary, word: "so", dependents: [] }
        , Slant { role: Secondary, word: "very", dependents: [] }
        ]
    }
  heavy = BigInt.fromInt 150
  light = BigInt.fromInt 75
  quietlyVery = quietlyIn Secondary
  quietlyPrimary = quietlyIn Primary
  quietlyIn role = Slant
    { role
    , word: "quietly"
    , dependents: [ Slant { role, word: "very", dependents: [] } ]
    }

-- | The reference settings at 1600, made when a check asks for them, not
-- | while the module loads.
referenceSettings ∷ Unit → Settings
referenceSettings _ = settingsAt (fromInt 1600)

-- | The fixed metric with an ascent of 5 (review round 3, F1).
shortAscent ∷ TextMetrics
shortAscent = (fixedMetrics 1600)
  { ascent = fromMaybe noLength (mkLength (fromInt 5)) }

-- | The fixtures' settings with text and hang gaps of 76, in the short
-- | ascent's style, or why `mkStyle` refused it; made when a check asks.
shortAscentStyle ∷ Unit → Either String Style
shortAscentStyle _ = lmap show closed
  where
  settings = fixtureSettings { textGap = fromInt 76, hangGap = fromInt 76 }
  closed =
    mkStyle shortAscent settings ∷ Either (Variant (StyleErrors ())) Style

-- | The diagram laid out in the short ascent's style, or why not.
drawnShortAscent ∷ Diagram → Either String Drawing
drawnShortAscent diagram = shortAscentStyle unit >>= flip laidOut diagram

-- | "quietly" in the principal's role under "entertainment", "very" in
-- | the dependent's role hanging from it, and "still" in the dependent's
-- | role hanging from "very".
mixed ∷ Role → Role → Diagram
mixed principalRole dependentRole = subjectWith
  [ Slant
      { role: principalRole
      , word: "quietly"
      , dependents: [ dependent "very" [ dependent "still" [] ] ]
      }
  ]
  where
  dependent word dependents = Slant { role: dependentRole, word, dependents }

type Widths =
  { legs ∷ Array BigInt, very ∷ Maybe BigInt, still ∷ Maybe BigInt }

-- | The widths of the legs and of the dependents' slants.
widthsOf ∷ Drawing → Widths
widthsOf drawing =
  { legs: map widthOf (levelLegs drawing)
  , very: slantWidth "very"
  , still: slantWidth "still"
  }
  where
  slantWidth word = do
    label ← labelNamed word drawing
    widthOf <$> ownSlant (referenceSettings unit).textGap drawing label

-- | "entertainment | was" with the slants under the subject.
subjectWith ∷ Array Branch → Diagram
subjectWith branches = ClauseDiagram
  { role: Primary
  , first: Plain
      { words: NonEmptyArray.singleton "entertainment"
      , branches
      , appositive: Nothing
      , clauses: []
      , port: NoPort
      }
  , rest:
      [ { divider: SubjectPredicate Primary
        , slot: Plain
            { words: NonEmptyArray.singleton "was"
            , branches: []
            , appositive: Nothing
            , clauses: []
            , port: NoPort
            }
        }
      ]
  }
