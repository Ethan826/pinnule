-- | A refused relative clause at the command line (P3-T02b ruling 3): the
-- | refusal fixture, "I know the man that I met who lives here." with
-- | both clauses on "man", is checked and rendered to nothing, the
-- | refusal reported once at its path, and no file written. Correction
-- | 3: "The man to whom I spoke with Mary left." checks and renders (F1),
-- | and a clause of 1,200 nested phrases checks to the depth refusal at
-- | its path, not a thrown error (F2). Correction 4 (owner ruling R9): a
-- | relative word in joined phrases is checked and rendered to its
-- | refusal, nothing drawn. Correction 5 (owner ruling R10): so is a
-- | relative word heading a conjunct of a compound part (F1), and an
-- | empty understood relative is checked to its refusal at its path (F3).
-- | Correction 6 (owner ruling R11): so is a relative word in a phrase on
-- | such a conjunct, "People friends of whom and Mary called left." (F1).
module Test.Program.CommandRelatives (commandRelativesSpec) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldMap)
import Data.Map as Map
import Data.String (Pattern(..))
import Data.String as String
import Data.Tuple (Tuple(..))
import Effect.Aff (Aff)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.Features.ValidateUnderstoodWord
  ( emptyUnderstood
  , emptyUnderstoodFailure
  )
import Test.FontDisk (garamondTexts, tablesAt)
import Test.Format.AnalysisRelativeCompound
  ( friendsOfWhom
  , friendsOfWhomFailures
  , peopleMaryAndWho
  , peopleMaryAndWhoFailures
  )
import Test.Format.AnalysisRelativeJoined
  ( toWhomAndWithMary
  , toWhomAndWithMaryFailures
  )
import Test.Format.AnalysisRelativeWalk (deepPhrases, deepPhrasesFailure)
import Test.Program.Memory (Disk, memoryCapabilities)
import Test.Program.Running (runOnDisk)
import Test.RelativeJson (twoOnMan)
import Test.RelativeTwoPhrases (twoPhrases)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

commandRelativesSpec ∷ Spec Unit
commandRelativesSpec = describe "Program.Command, relative clauses" do
  it "checks the refusal fixture, reporting the second clause once" do
    disk ← fixtureDisk
    runOnDisk memoryCapabilities disk [ "check", "two.json" ]
      `shouldEqual` Tuple refusal disk
  it "renders the refusal fixture to nothing, writing no file" do
    disk ← fixtureDisk
    runOnDisk memoryCapabilities disk
      [ "render", "two.json", "--out-dir", "out" ]
      `shouldEqual` Tuple refusal disk
  it "checks and renders a phrase-object relative before a phrase" do
    disk ← fixtureDisk
    map outcomeShape
      [ runOnDisk memoryCapabilities disk [ "check", "phrases.json" ]
      , runOnDisk memoryCapabilities disk [ "render", "phrases.json" ]
      ]
      `shouldEqual`
        [ { exit: 0, stderr: "", drawn: false }
        , { exit: 0, stderr: "", drawn: true }
        ]
  it "checks and renders a relative in joined phrases to its refusal" do
    disk ← fixtureDisk
    map (runOnDisk memoryCapabilities disk)
      [ [ "check", "joined.json" ]
      , [ "render", "joined.json", "--out-dir", "out" ]
      ]
      `shouldEqual` Array.replicate 2 (Tuple joinedRefusal disk)
  it "checks and renders a relative in a compound part to its refusal" do
    disk ← fixtureDisk
    map (runOnDisk memoryCapabilities disk)
      [ [ "check", "compound.json" ]
      , [ "render", "compound.json", "--out-dir", "out" ]
      ]
      `shouldEqual` Array.replicate 2 (Tuple compoundRefusal disk)
  it "checks and renders a relative in a phrase on a conjunct to its refusal"
    do
      disk ← fixtureDisk
      map (runOnDisk memoryCapabilities disk)
        [ [ "check", "phraseCompound.json" ]
        , [ "render", "phraseCompound.json", "--out-dir", "out" ]
        ]
        `shouldEqual` Array.replicate 2 (Tuple phraseCompoundRefusal disk)
  it "checks an empty understood relative to its refusal at its path" do
    disk ← fixtureDisk
    runOnDisk memoryCapabilities disk [ "check", "understood.json" ]
      `shouldEqual` Tuple
        { stdout: ""
        , stderr: failureLine emptyUnderstoodFailure
        , exit: 1
        }
        disk
  it "checks 1,200 nested phrases in a clause to the depth refusal" do
    disk ← fixtureDisk
    runOnDisk memoryCapabilities disk [ "check", "deep.json" ]
      `shouldEqual` Tuple
        { stdout: ""
        , stderr: deepPhrasesFailure.path <> ": expected "
            <> deepPhrasesFailure.expected
            <> ", found "
            <> deepPhrasesFailure.found
            <> "\n"
        , exit: 1
        }
        disk
  where
  joinedRefusal =
    { stdout: ""
    , stderr: foldMap failureLine toWhomAndWithMaryFailures
    , exit: 1
    }
  compoundRefusal =
    { stdout: ""
    , stderr: foldMap failureLine peopleMaryAndWhoFailures
    , exit: 1
    }
  phraseCompoundRefusal =
    { stdout: ""
    , stderr: foldMap failureLine friendsOfWhomFailures
    , exit: 1
    }
  failureLine failure = failure.path <> ": expected " <> failure.expected
    <> ", found "
    <> failure.found
    <> "\n"
  refusal =
    { stdout: ""
    , stderr: "alternatives[0].predicate.directObject.modifiers[2]"
        <> ".relativeClause: expected two relative clauses on one "
        <> "antecedent are not drawn yet, found an object\n"
    , exit: 1
    }

-- | Whether the command succeeded, what it said on standard error, and
-- | whether it printed a drawing.
outcomeShape
  ∷ ∀ d
  . Tuple { stdout ∷ String, stderr ∷ String, exit ∷ Int } d
  → { exit ∷ Int, stderr ∷ String, drawn ∷ Boolean }
outcomeShape (Tuple outcome _) =
  { exit: outcome.exit
  , stderr: outcome.stderr
  , drawn: String.contains (Pattern "<svg") outcome.stdout
  }

-- | A disk holding the refusal fixture, the phrase-object relative before
-- | a phrase, the clause of 1,200 nested phrases and EB Garamond's
-- | metrics.
fixtureDisk ∷ Aff Disk
fixtureDisk = diskOf <$> garamondTexts
  where
  diskOf texts = Map.fromFoldable
    ( [ Tuple "two.json" twoOnMan
      , Tuple "phrases.json" (encodedAnalysis twoPhrases.analysis)
      , Tuple "deep.json" deepPhrases
      , Tuple "joined.json" toWhomAndWithMary
      , Tuple "compound.json" peopleMaryAndWho
      , Tuple "phraseCompound.json" friendsOfWhom
      , Tuple "understood.json" emptyUnderstood
      ]
        <> tablesAt texts "fonts/eb-garamond/metrics.json"
    )
