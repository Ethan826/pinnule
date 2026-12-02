-- | Each gallery analysis (`docs/gallery/<name>.json`), in JSON v2,
-- | decodes to the analysis built here by hand. `scripts/gallery.test.mjs`
-- | renders the same files and requires the committed drawings byte for
-- | byte, so together they pin the migration to v2 (P2-T01 ruling 7).
module Test.Format.Gallery (gallerySpec) where

import Prelude

import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Test.CompoundAnalyses
  ( anxiousWives
  , bothFriendAndFoe
  , cottonGrows
  , everyStalk
  , formsAndKinds
  , jamesAndJohn
  , jamesStudies
  , onSundays
  )
import Test.CorpusAnalyses (highlyEnjoyable, veryQuietly)
import Test.Analyses
  ( adjective
  , adverb
  , analysisOf
  , clauseOf
  , clearThinking
  , coldRain
  , loveConquers
  , phrase
  , verb
  )
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.PhraseAnalyses
  ( diedIntoNoon
  , justBelowTheFalls
  , observatoryInEurope
  , onlyInTheAtmosphere
  , pitchOfTheNote
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

gallerySpec ∷ Spec Unit
gallerySpec = describe "the gallery's analyses" do
  it "decode, each, to the analysis built by hand" do
    for_ entries \{ name, analysis } → do
      text ← liftEffect
        (readTextFile UTF8 ("docs/gallery/" <> name <> ".json"))
      { name, decoded: decodedAnalysis text }
        `shouldEqual` { name, decoded: Right analysis }

-- | One entry per required example name of the examples gate.
entries ∷ Array { name ∷ String, analysis ∷ Analysis }
entries =
  [ { name: "noun-subject", analysis: loveConquers }
  , { name: "pronoun-subject", analysis: sheSings }
  , { name: "verb-phrase", analysis: birdsAreSinging }
  , { name: "article", analysis: theBellRang }
  , { name: "adjective", analysis: tallTreesSway }
  , { name: "attributive-noun", analysis: coldRain }
  , { name: "adverb", analysis: leavesFallQuietly }
  , { name: "direct-object", analysis: dogsChaseCats }
  , { name: "object-modifiers", analysis: clearThinking }
  , { name: "alternatives", analysis: frenchTeachers }
  , { name: "adverb-of-adjective", analysis: highlyEnjoyable }
  , { name: "adverb-of-adverb", analysis: veryQuietly }
  , { name: "phrase-on-noun", analysis: observatoryInEurope }
  , { name: "phrase-on-verb", analysis: diedIntoNoon }
  , { name: "nested-phrase", analysis: pitchOfTheNote }
  , { name: "adverb-of-phrase", analysis: onlyInTheAtmosphere }
  , { name: "adverb-of-preposition", analysis: justBelowTheFalls }
  , { name: "compound-subject", analysis: formsAndKinds }
  , { name: "compound-predicate", analysis: jamesStudies }
  , { name: "shared-object", analysis: jamesAndJohn }
  , { name: "compound-object", analysis: everyStalk }
  , { name: "compound-phrase-object", analysis: cottonGrows }
  , { name: "shared-modifier", analysis: onSundays }
  , { name: "understood-joiner", analysis: anxiousWives }
  , { name: "correlative", analysis: bothFriendAndFoe }
  ]

sheSings ∷ Analysis
sheSings = analysisOf "She sings." []
  ( clauseOf { head: Head.Pronoun "She", modifiers: [] } (verb "sings" [])
      Nothing
      []
  )

birdsAreSinging ∷ Analysis
birdsAreSinging = analysisOf "Birds are singing." []
  (clauseOf (phrase "Birds" []) (verb "are" [ "singing" ]) Nothing [])

theBellRang ∷ Analysis
theBellRang = analysisOf "The bell rang." []
  ( clauseOf (phrase "bell" [ Modifier.Article "The" ]) (verb "rang" [])
      Nothing
      []
  )

tallTreesSway ∷ Analysis
tallTreesSway = analysisOf "Tall trees sway." []
  ( clauseOf (phrase "trees" [ adjective "Tall" ]) (verb "sway" [])
      Nothing
      []
  )

leavesFallQuietly ∷ Analysis
leavesFallQuietly = analysisOf "The leaves fall quietly." []
  ( clauseOf (phrase "leaves" [ Modifier.Article "The" ]) (verb "fall" [])
      Nothing
      [ adverb "quietly" ]
  )

dogsChaseCats ∷ Analysis
dogsChaseCats = analysisOf "Dogs chase cats." []
  ( clauseOf (phrase "Dogs" []) (verb "chase" []) (Just (phrase "cats" []))
      []
  )

-- | "French" as an adjective, then as an attributive noun.
frenchTeachers ∷ Analysis
frenchTeachers = analysisOf "French teachers protest."
  [ teachersWith (Modifier.AttributiveNoun "French") ]
  (teachersWith (adjective "French"))
  where
  teachersWith modifier = clauseOf (phrase "teachers" [ modifier ])
    (verb "protest" [])
    Nothing
    []
