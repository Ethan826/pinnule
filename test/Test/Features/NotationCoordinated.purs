-- | Coordinated modifiers from analysis to diagram (P2-T04b rulings 1 and
-- | 2): validation counts a written joiner and not an understood one, and
-- | notation hangs a coordination as one `Coordination` branch among the
-- | word's other modifiers, each conjunct the branch it would be alone, an
-- | understood joiner labeled "x" (owner, 2026-12-16), and every word in
-- | the diagram's labels.
module Test.Features.NotationCoordinated (notationCoordinatedSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..), isRight)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Diagram(..), Part(..), Role(..))
import Domain.Diagram.Labels (diagramLabels)
import Domain.Grammar (Analysis)
import Features.Notation (diagrams)
import Test.Analyses
  ( adjective
  , analysisOf
  , clauseOf
  , invalid
  , mismatchAt
  , phrase
  , validated
  , verb
  )
import Test.Compounds (conjunction)
import Test.CoordinatedAnalyses
  ( deliberatelyAndPresumptuously
  , mentalMoralMuscular
  , nounsCoordinated
  )
import Test.Deferred (deferred)
import Test.PhraseAnalyses (onVerb, prepPhrase, the)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

notationCoordinatedSpec ∷ Spec Unit
notationCoordinatedSpec = describe "coordinated modifiers, notation" do
  it "does not count an understood joiner's word (C12)" $ deferred \_ →
    isRight (validated mentalMoralMuscular) `shouldEqual` true
  it "counts a written joiner's word, which the sentence must hold"
    $ deferred \_ →
        validated bothWritten
          `shouldEqual` invalid (mismatchAt 0 [] [ "and" ]) []
  it "hangs C12's adjectives as one coordination beside \"The\""
    $ deferred \_ →
        subjectBranches mentalMoralMuscular `shouldEqual` Right
          [ slant "The"
          , Coordination
              { role: Secondary
              , joinerRole: Connector
              , first: slant "mental"
              , rest: NonEmptyArray.cons'
                  { joiner: "x", branch: slant "moral" }
                  [ { joiner: "and", branch: slant "muscular" } ]
              }
          ]
  it "hangs C13's adverbs as one coordination from the verb" $ deferred \_ →
    verbBranches deliberatelyAndPresumptuously `shouldEqual` Right
      [ Coordination
          { role: Secondary
          , joinerRole: Connector
          , first: slant "deliberately"
          , rest: NonEmptyArray.singleton
              { joiner: "and", branch: slant "presumptuously" }
          }
      ]
  it "labels every word of C12 and its joiners, the understood one as x"
    $ deferred \_ →
        labelsOf mentalMoralMuscular `shouldEqual` Right
          [ "powers"
          , "The"
          , "mental"
          , "x"
          , "moral"
          , "and"
          , "muscular"
          , "are"
          , "improved"
          , "by"
          , "use"
          ]

-- | C12 with its understood joiner written, so "and" twice, which the
-- | sentence has once.
bothWritten ∷ Analysis
bothWritten = analysisOf
  "The mental, moral, and muscular powers are improved by use."
  []
  ( clauseOf (phrase "powers" [ the "The", coordinated ])
      (verb "are" [ "improved" ])
      Nothing
      [ onVerb (prepPhrase "by" (phrase "use" [])) ]
  )
  where
  coordinated = nounsCoordinated (adjective "mental")
    ( NonEmptyArray.cons' (conjunction "and" (adjective "moral"))
        [ conjunction "and" (adjective "muscular") ]
    )

slant ∷ String → Branch
slant word = Slant { role: Secondary, word, dependents: [] }

subjectBranches ∷ Analysis → Either String (Array Branch)
subjectBranches analysis = firstDiagram analysis <#> subjectOf
  where
  subjectOf (ClauseDiagram baseline) = branchesOf baseline.first

verbBranches ∷ Analysis → Either String (Array Branch)
verbBranches analysis = firstDiagram analysis <#> verbOf
  where
  verbOf (ClauseDiagram baseline) =
    Array.concatMap (branchesOf <<< _.slot) baseline.rest

labelsOf ∷ Analysis → Either String (Array String)
labelsOf analysis = diagramLabels <$> firstDiagram analysis

firstDiagram ∷ Analysis → Either String Diagram
firstDiagram analysis =
  bimap show (NonEmptyArray.head <<< diagrams) (validated analysis)

branchesOf ∷ Part → Array Branch
branchesOf part = case part of
  Plain slot → slot.branches
  Forked _ → []
