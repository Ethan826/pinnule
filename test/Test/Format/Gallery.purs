-- | Each gallery analysis (`docs/gallery/<name>.json`), in JSON v2,
-- | decodes to the analysis built here by hand. `scripts/gallery.test.mjs`
-- | renders the same files and requires the committed drawings byte for
-- | byte, so together they pin the migration to v2 (P2-T01 ruling 7).
-- | Every analysis the directory holds, read from it rather than listed
-- | here, draws every alternative with no bounds or clearance fault under
-- | EB Garamond's metrics, as the command line draws it (P2-T04d ruling
-- | 6), so that a gallery drawing written again cannot bring a fault with
-- | it.
module Test.Format.Gallery (gallerySpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), stripSuffix)
import Data.Traversable (traverse)
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Domain.TextMetrics (TextMetrics)
import Effect (Effect)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile, readdir)
import Test.Fonts (ebGaramondMetrics)
import Test.Previews (Preview, faultsOf)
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
import Test.AppositiveAnalyses (lampOfLife)
import Test.ComplementGallery
  ( breadLookedAndSmelled
  , electedMaryCaptain
  , gardenLooksLovely
  , roadLongAndDusty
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
import Test.NameAnalyses
  ( charterOak
  , elizabethsFavoriteSailed
  , hisMastersBreast
  , johnTheDisciple
  )
import Test.PhraseAnalyses
  ( diedIntoNoon
  , justBelowTheFalls
  , observatoryInEurope
  , onlyInTheAtmosphere
  , pitchOfTheNote
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

gallerySpec ∷ Spec Unit
gallerySpec = describe "the gallery's analyses" do
  it "decode, each, to the analysis built by hand" do
    for_ entries \{ name, analysis } → do
      text ← liftEffect
        (readTextFile UTF8 (galleryDirectory <> "/" <> name <> ".json"))
      { name, decoded: decodedAnalysis text }
        `shouldEqual` { name, decoded: Right analysis }
  it "draw, every alternative of every one, with no fault in EB Garamond"
    do
      inventory ← liftEffect galleryInventory
      Array.filter (_ `Array.notElem` map _.name inventory)
        (map _.name entries)
        `shouldEqual` []
      measuring ← ebGaramondMetrics
      either fail (_ `shouldEqual` []) (measuring >>= faultsIn inventory)

galleryDirectory ∷ String
galleryDirectory = "docs/gallery"

-- | Every analysis in the gallery, as `npm run gallery` draws it: each
-- | `.json` file directly in its directory, named without the suffix.
galleryInventory ∷ Effect (Array Preview)
galleryInventory = readdir galleryDirectory
  >>= traverse readEntry <<< Array.mapMaybe (stripSuffix (Pattern ".json"))
  where
  readEntry name = { name, json: _ } <$> readTextFile UTF8
    (galleryDirectory <> "/" <> name <> ".json")

-- | Every fault of every entry, each named with its entry.
faultsIn ∷ Array Preview → TextMetrics → Either String (Array String)
faultsIn inventory metrics = join <$> traverse named inventory
  where
  named entry = map (prefixed entry.name) <$> faultsOf metrics entry
  prefixed name fault = name <> ": " <> fault

-- | One entry per required example name of the examples gate, and the
-- | mixed golden case, S05 (P2-T05b ruling 7).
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
  , { name: "name", analysis: charterOak }
  , { name: "possessive", analysis: elizabethsFavoriteSailed }
  , { name: "nested-possessive", analysis: hisMastersBreast }
  , { name: "appositive", analysis: johnTheDisciple }
  , { name: "compound-appositive", analysis: lampOfLife }
  , { name: "subjective-complement", analysis: gardenLooksLovely }
  , { name: "compound-complement", analysis: roadLongAndDusty }
  , { name: "shared-complement", analysis: breadLookedAndSmelled }
  , { name: "objective-complement", analysis: electedMaryCaptain }
  ]

sheSings ∷ Analysis
sheSings = analysisOf "She sings." []
  ( clauseOf
      { head: Head.Pronoun "She", modifiers: [], appositive: Nothing }
      (verb "sings" [])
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
