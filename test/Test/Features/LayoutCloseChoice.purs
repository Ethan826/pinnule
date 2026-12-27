-- | Which line is drawn (G4c procedure steps 2 and 5): the close line
-- | where it applies and is shorter, the ordinary line where the close
-- | slot fails to measure, and where the first part is excluded. Widths
-- | from the fixed metric at 1600 and the reference settings
-- | (`Test.CloseLineFixtures`).
module Test.Features.LayoutCloseChoice (layoutCloseChoiceSpec) where

import Prelude

import Data.Either (Either(..))
import Domain.Diagram (Part(..))
import Test.CloseLineFixtures
  ( crowdedSlot
  , forkedSubject
  , objectRest
  , subjectRest
  , widthsOf
  , widthsWith
  , withAppositive
  , withClause
  )
import Test.Deferred (deferred)
import Test.LayoutDiagrams (slotOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCloseChoiceSpec ∷ Spec Unit
layoutCloseChoiceSpec = describe "Features.Layout, which line is drawn" do
  it "draws a crowded subject's line shorter" $ deferred \_ →
    map shorter (widthsOf (Plain crowdedSlot) subjectRest)
      `shouldEqual` Right true
  it "gives the ordinary line when the close slot fails to measure"
    $ deferred \_ →
        -- A lowered measuring too wide to be shorter gives the ordinary
        -- line by the check; a refused one must give the same.
        map _.refused (widthsOf (Plain crowdedSlot) subjectRest)
          `shouldEqual` map _.usual
            (widthsWith tooWide (Plain crowdedSlot) subjectRest)
  it "keeps a forked subject's ordinary line" $ deferred \_ →
    map same (widthsOf (Forked forkedSubject) subjectRest)
      `shouldEqual` Right true
  it "keeps an appositive's ordinary line" $ deferred \_ →
    map same (widthsOf (Plain withAppositive) subjectRest)
      `shouldEqual` Right true
  it "keeps the ordinary line of a subject that holds a clause"
    $ deferred \_ →
        map same (widthsOf (Plain withClause) subjectRest)
          `shouldEqual` Right true
  it "keeps the ordinary line before another divider" $ deferred \_ →
    map same (widthsOf (Plain crowdedSlot) objectRest)
      `shouldEqual` Right true
  where
  shorter widths = widths.usual < widths.refused
  same widths = widths.usual == widths.refused
  tooWide = Plain (slotOf "xxxxxxxxxxxxxxxxxxxxxxxx" [ "m", "n", "o" ])
