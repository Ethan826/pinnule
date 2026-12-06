-- | Decoding a skill run's `run.json` and `reasons.json` (P2-T08 rulings
-- | 4 and 5): what the report reads from each, and every way each can be
-- | malformed, named by its path.
module Test.Format.SkillRun (skillRunDecodingSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..))
import Data.String (Pattern(..), Replacement(..), replaceAll)
import Data.Tuple (Tuple(..))
import Format.SkillRun (Group(..), decodeManifest, decodeReasons)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | The text with each single quote made a double one.
json ∷ String → String
json = replaceAll (Pattern "'") (Replacement "\"")

-- | The paths of the manifest's failures, or its models and groups.
manifestOf
  ∷ String
  → Either (Array String)
      { models ∷ Array String, groups ∷ Array (Tuple String Group) }
manifestOf text = bimap failedPaths listed (decodeManifest (json text))
  where
  listed manifest =
    { models: NonEmptyArray.toArray manifest.models
    , groups: NonEmptyArray.toArray manifest.groups
    }

-- | The paths of the reasons' failures, or the reasons.
reasonsOf ∷ String → Either (Array String) (Array (Tuple String String))
reasonsOf text = bimap failedPaths identity (decodeReasons (json text))

failedPaths
  ∷ ∀ r. NonEmptyArray.NonEmptyArray { path ∷ String | r } → Array String
failedPaths failures = map _.path (NonEmptyArray.toArray failures)

skillRunDecodingSpec ∷ Spec Unit
skillRunDecodingSpec = describe "Format.SkillRun" do
  it "reads the models and groups and keeps the other fields unread"
    $ deferred \_ →
        manifestOf
          ( "{'commit': 'x', 'models': ['m', 'n'], 'groups': "
              <> "{'H01': 'held-out', 'C01': 'corpus', 'S01': 'in-skill'}, "
              <> "'sessions': []}"
          )
          `shouldEqual` Right
            { models: [ "m", "n" ]
            , groups:
                [ Tuple "H01" HeldOut
                , Tuple "C01" Corpus
                , Tuple "S01" InSkill
                ]
            }
  it "refuses a document with no models and no groups" $ deferred \_ →
    manifestOf "{}" `shouldEqual` Left [ "models", "groups" ]
  it "refuses an empty list of models and an empty object of groups"
    $ deferred \_ →
        manifestOf "{'models': [], 'groups': {}}"
          `shouldEqual` Left [ "models", "groups" ]
  it "refuses an unknown group" $ deferred \_ →
    manifestOf "{'models': ['m'], 'groups': {'C01': 'other'}}"
      `shouldEqual` Left [ "groups.C01" ]
  it "refuses a model name or an id that is not one path component"
    $ deferred \_ →
        manifestOf
          ( "{'models': ['a/b', '.', '..', ''], "
              <> "'groups': {'x/y': 'corpus', '..': 'corpus'}}"
          )
          `shouldEqual` Left
            [ "models[0]"
            , "models[1]"
            , "models[2]"
            , "models[3]"
            , "groups[\"x/y\"]"
            , "groups[\"..\"]"
            ]
  it "refuses a model named twice" $ deferred \_ →
    manifestOf "{'models': ['m', 'm'], 'groups': {'C01': 'corpus'}}"
      `shouldEqual` Left [ "models[1]" ]
  it "refuses text that is not JSON" $ deferred \_ →
    manifestOf "{" `shouldEqual` Left [ "" ]
  it "reads reasons as an object of strings" $ deferred \_ →
    reasonsOf "{'m/C01': 'the reference names it'}"
      `shouldEqual` Right [ Tuple "m/C01" "the reference names it" ]
  it "refuses a blank reason and a reason with a line break" $ deferred \_ →
    reasonsOf "{'m/C01': ' ', 'm/C02': 'one\\ntwo', 'm/C03': 'a\\rb'}"
      `shouldEqual` Left [ "[\"m/C01\"]", "[\"m/C02\"]", "[\"m/C03\"]" ]
  it "refuses a reason with a Unicode line or paragraph separator"
    $ deferred \_ →
        reasonsOf
          ( "{'m/C01': 'one\\u2028two', 'm/C02': 'one\\u2029two', "
              <> "'m/C03': 'one\\u0085two'}"
          )
          `shouldEqual` Left [ "[\"m/C01\"]", "[\"m/C02\"]", "[\"m/C03\"]" ]
