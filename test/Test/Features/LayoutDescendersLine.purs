-- | Slants clear the descenders of every word on their line (P2-T04d
-- | rulings 4 and 5): a neighboring slot's ink, a phrase's horizontal and
-- | where it ends, a phrase's adverbs against its object's descenders as
-- | drawn, coordinated or not, and a coordination of modifiers moved
-- | whole. The fixed metric at 1600 and the reference settings, as in
-- | `Test.Features.LayoutDescenders`. A phrase's slant beside wide ink is
-- | in `Test.Features.LayoutDescendersWide`, run here.
module Test.Features.LayoutDescendersLine (layoutDescendersLineSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Diagram, Port(..), Role(..))
import Program.Render (checkedAnalysis)
import Test.AnalysisJson (loveConquersWith)
import Test.Deferred (deferred)
import Test.DescendersLayout
  ( deepInk
  , centeredReceiving
  , drawnWith
  , faultsOf
  , figureDepth
  , relativeXs
  , horizontalOf
  , ink
  , phraseWith
  , whole
  , wordFromLanding
  )
import Test.Features.LayoutDescendersWide (layoutDescendersWideSpec)
import Test.LayoutDiagrams (clause, slotOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldNotEqual)

layoutDescendersLineSpec ∷ Spec Unit
layoutDescendersLineSpec = do
  alongTheLineSpec
  layoutDescendersWideSpec

alongTheLineSpec ∷ Spec Unit
alongTheLineSpec =
  describe "Features.Layout, slants clear descenders along the line" do
    it "moves the next slot's slant past ink overhanging this one's padding"
      $ deferred \_ →
          -- g's ink runs from 1360 to 6360, far past "xg" and its padding,
          -- under the divider and the predicate's first slant.
          faultsOf [ ink "g" 0 5000 ]
            (clause (slotOf "xg" []) (slotOf "v" [ "m" ]) [])
            `shouldEqual` Right []
    it "moves a slant on a phrase's horizontal past a g under it"
      $ deferred \_ →
          faultsOf [ ink "g" 0 960 ] phraseOnVerb `shouldEqual` Right []
    it "keeps a phrase's horizontal when the moved slant stays within it"
      $ deferred \_ → do
          -- g's box lies under "n"'s slant, which moves past it but stays
          -- within the stretch of "xxgx" and its padding: the horizontal
          -- ends where it does with no descenders.
          faultsOf gInk within `shouldEqual` Right []
          map (map _.slants <<< horizontalOf) (drawnWith gInk within)
            `shouldNotEqual` map (map _.slants <<< horizontalOf)
              (drawnWith [] within)
          map (map _.end <<< horizontalOf) (drawnWith gInk within)
            `shouldEqual` map (map _.end <<< horizontalOf)
              (drawnWith [] within)
    it "sets a phrase's adverb off the object's descenders where drawn"
      $ deferred \_ →
          -- The object's modifier "n" moves the object right of the
          -- junction, so a's box, 2300 to 2000 before its origin, lies
          -- where it is drawn, not where the object was measured.
          faultsOf [ ink "a" (-2300) (-2000) ] withModifiedObject
            `shouldEqual` Right []
    it "leaves a phrase's adverb in place when the object as drawn clears"
      $ deferred \_ →
          drawnWith [ ink "a" (-300) (-140) ] withModifiedObject
            `shouldEqual` drawnWith [] withModifiedObject
    it "refuses a coordinated adverb of a whole phrase in the decoder"
      $ deferred \_ →
          checkedAnalysis coordinatedPhraseJson `shouldEqual` Left
            [ "alternatives[0].subject.modifiers[0].phrase.modifiers[0]: "
                <> "expected one key: \"adverb\", found the key \"coordinated\""
            ]
    it "fits the receiving word past the rising side at the first depth"
      $ deferred \_ → do
          -- R12: fit the descender to the right of the rising side
          -- before trying a deeper figure. 1.85 × 1120 rounds to 99
          -- depth steps of 21 units.
          map figureDepth (drawnWith [ ink "a" (-300) 1100 ] adverbAtJunction)
            `shouldEqual` Right (Just (whole 2079))
          -- The ink starts 300 before the word and must lie 100 units
          -- past the side's rightmost corner, 37.5 × 21 / 29 past the
          -- landing. The least whole distance is 300 + 128 = 428.
          map (wordFromLanding "ab")
            (drawnWith [ ink "a" (-300) 1100 ] adverbAtJunction)
            `shouldEqual` Right (Just (whole 428))
          faultsOf [ ink "a" (-300) 1100 ] adverbAtJunction
            `shouldEqual` Right []
    it "moves the receiving word and its centered attachment group together"
      $ deferred \_ → do
          let inkBesideFigure = [ ink "a" (-800) 100 ]
          faultsOf inkBesideFigure withModifiedObject `shouldEqual` Right []
          map (centeredReceiving "ab" 1920)
            (drawnWith inkBesideFigure withModifiedObject)
            `shouldEqual` Right (Just true)
          map figureDepth (drawnWith inkBesideFigure withModifiedObject)
            `shouldEqual` Right (Just (whole 2079))
          -- The same 128-unit gap, with the ink 800 left of the word.
          map (wordFromLanding "ab")
            (drawnWith inkBesideFigure withModifiedObject)
            `shouldEqual` Right (Just (whole 928))
    it "spaces a coordination's slants 3861 apart, with no descenders"
      $ deferred \_ →
          -- "and" keeps 1084 from m's slant and may end 103 past n's
          -- (G4b; `Test.Features.LayoutPrintObjects` works them at these
          -- settings), so m and n stand 1084 + 2880 - 103 = 3861 apart,
          -- and o 4029 past n. The word advances 10560 and the group
          -- spans 7890, so its first attachment is ceil((10560 - 7890) /
          -- 2) = 1335.
          map (relativeXs "xxxxgxxxxxg")
            (drawnWith [] (subjectWith "xxxxgxxxxxg" coordinated))
            `shouldEqual` Right (Just [ whole 1335, whole 5196, whole 9225 ])
    it "moves a coordination whole when only its last slant meets a g"
      $ deferred \_ → do
          -- Relative to the word, the first g lies 3840 to 4800, which
          -- the centered slant at 5196 clears (from 4800 + 133 = 4933).
          -- The last g lies 8640 to 9600, and the centered o at 9225
          -- stands over its ink, so the whole group moves to the nearest
          -- place where every slant clears (G4c ruling 2): 263 left,
          -- where the second stands at 4933, just clear of the first g.
          -- Its first two slants are then 1335 - 263 = 1072 and 5196 -
          -- 263 = 4933, with their spacing intact.
          map (map (Array.take 2) <<< relativeXs "xxxxgxxxxgx")
            (drawnWith gInk (subjectWith "xxxxgxxxxgx" coordinated))
            `shouldEqual` Right (Just [ whole 1072, whole 4933 ])
          faultsOf gInk (subjectWith "xxxxgxxxxgx" coordinated)
            `shouldEqual` Right []
    it "clears a deep g with a coordination's slants below its dashed line"
      $ deferred \_ →
          -- g's box runs from 6160 to 7120 and 5000 down. The first
          -- slant's continuation below the dashed line and the last
          -- slant, one stroke from the line, both clear it.
          faultsOf [ deepInk "g" 0 960 5000 ]
            ( clause
                { words: NonEmptyArray.singleton "xxxxxxg"
                , branches: [ coordinationOf "m" "n" ]
                , appositive: Nothing
                , clauses: []
                , port: NoPort
                }
                (slotOf "v" [])
                []
            )
            `shouldEqual` Right []
  where
  gInk = [ ink "g" 0 960 ]
  within = phraseWith "xxgx" [ "m", "n" ] []

coordinatedPhraseJson ∷ String
coordinatedPhraseJson = loveConquersWith _
  { sentence = "\"Love m and n of x conquers.\""
  , subject =
      """{"head":{"noun":"Love"},"modifiers":[{"phrase":{
    "preposition":"of","object":{"head":{"noun":"x"}},"modifiers":[
    {"coordinated":{"conjuncts":[{"adverb":"m"},{"adverb":"n"}],
    "joiners":["and"]}}]}}]}"""
  }

-- | "v" with "in xxg", "m" and "n" hanging from the object.
phraseOnVerb ∷ Diagram
phraseOnVerb = phraseWith "xxg" [ "m", "n" ] []

-- | "v" with "in ab", "n" modifying "ab" and "m" the whole phrase.
withModifiedObject ∷ Diagram
withModifiedObject = phraseWith "ab" [ "n" ]
  [ Slant { role: Secondary, word: "m", dependents: [] } ]

-- | Two plain slants coordinated by "and".
coordinationOf ∷ String → String → Branch
coordinationOf first second = Coordination
  { role: Secondary
  , joinerRole: Connector
  , first: plainSlant first
  , rest: NonEmptyArray.singleton { joiner: "and", branch: plainSlant second }
  }
  where
  plainSlant word = Slant { role: Secondary, word, dependents: [] }

-- | "v" with "in ab" hanging from it, "m" modifying the whole phrase.
adverbAtJunction ∷ Diagram
adverbAtJunction = phraseWith "ab" []
  [ Slant { role: Secondary, word: "m", dependents: [] } ]

-- | A clause whose subject is the word given with the branches given.
subjectWith ∷ String → Array Branch → Diagram
subjectWith word branches = clause
  { words: NonEmptyArray.singleton word
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
  (slotOf "v" [])
  []

-- | "m" and "n" coordinated, then "o" with "very" hanging from it, so
-- | that the slot fits extents.
coordinated ∷ Array Branch
coordinated =
  [ Coordination
      { role: Secondary
      , joinerRole: Connector
      , first: plain "m" []
      , rest: NonEmptyArray.singleton { joiner: "and", branch: plain "n" [] }
      }
  , plain "o" [ plain "very" [] ]
  ]
  where
  plain word dependents = Slant { role: Secondary, word, dependents }
