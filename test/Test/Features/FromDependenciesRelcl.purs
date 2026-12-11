-- | The bridge's refusal of a relative clause, pinned as it stands (P3-T02b
-- | ruling 6): `acl:relcl` stays refused, with its kind, the word it names
-- | and its wording, until P3-T11 reads it; the bridge's own tests are
-- | unchanged.
module Test.Features.FromDependenciesRelcl (fromDependenciesRelclSpec) where

import Prelude

import Data.String (joinWith)
import Test.Conllu.Expected (Expected(..))
import Test.Conllu.Verdict (bridged, mismatches)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

fromDependenciesRelclSpec ∷ Spec Unit
fromDependenciesRelclSpec = describe "the bridge, acl:relcl" do
  it "refuses a relative clause by its relation, naming its verb"
    $ deferred \_ →
        mismatches
          ( RefusalExpected
              { code: "unsupported-relation"
              , culprit: "4"
              , says: "\"called\" has the relation acl:relcl"
              }
          )
          (bridged manWhoCalledLeft)
          `shouldEqual` []

-- | "The man who called left.", as a parser writes it.
manWhoCalledLeft ∷ String
manWhoCalledLeft = joinWith "\n"
  [ "# text = The man who called left."
  , "1\tThe\tthe\tDET\tDT\t_\t2\tdet\t_\t_"
  , "2\tman\tman\tNOUN\tNN\t_\t5\tnsubj\t_\t_"
  , "3\twho\twho\tPRON\tWP\t_\t4\tnsubj\t_\t_"
  , "4\tcalled\tcall\tVERB\tVBD\t_\t2\tacl:relcl\t_\t_"
  , "5\tleft\tleave\tVERB\tVBD\t_\t0\troot\t_\tSpaceAfter=No"
  , "6\t.\t.\tPUNCT\t.\t_\t5\tpunct\t_\t_"
  , ""
  ]
