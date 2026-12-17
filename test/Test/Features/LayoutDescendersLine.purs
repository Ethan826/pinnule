-- | Slants clear the descenders of every word on their line (P2-T04d
-- | rulings 4 and 5): a neighboring slot's ink, a phrase's horizontal and
-- | where it ends, a phrase's adverbs against its object's descenders as
-- | drawn, coordinated or not, and a coordination of modifiers moved
-- | whole. The fixed metric at 1600 and the reference settings, as in
-- | `Test.Features.LayoutDescenders`.
module Test.Features.LayoutDescendersLine (layoutDescendersLineSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Diagram, Part(..), Port(..), Role(..))
import Test.Deferred (deferred)
import Test.DescendersLayout
  ( deepInk
  , drawnWith
  , faultsOf
  , hangingXs
  , horizontalOf
  , ink
  , whole
  )
import Test.LayoutDiagrams (clause, slotOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldNotEqual)

layoutDescendersLineSpec ∷ Spec Unit
layoutDescendersLineSpec =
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
    it "grows a phrase's horizontal by the padding past a slant moved beyond"
      $ deferred \_ → do
          -- g's ink runs 1000 before its origin to 2000 past it, under
          -- "m", which moves past the end of "xg" and its padding: the
          -- horizontal ends the padding of 400 past it.
          faultsOf wide (phraseWith "xg" [ "m" ] []) `shouldEqual` Right []
          map (map grownBy <<< horizontalOf)
            (drawnWith wide (phraseWith "xg" [ "m" ] []))
            `shouldEqual` Right (Just (Just (whole 400)))
          map (map _.end <<< horizontalOf)
            (drawnWith [] (phraseWith "xg" [ "m" ] []))
            `shouldNotEqual` map (map _.end <<< horizontalOf)
              (drawnWith wide (phraseWith "xg" [ "m" ] []))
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
    it "moves coordinated adverbs of a phrase whole past a descender"
      $ deferred \_ →
          faultsOf [ ink "a" 0 960 ]
            (phraseWith "xxxxa" [] [ coordinationOf "m" "n" ])
            `shouldEqual` Right []
    it "sets a phrase's first adverb off a descender beside the junction"
      $ deferred \_ →
          -- The object's a stands at the padding, 400 past the junction,
          -- its ink from 300 before its origin: 100 past the junction,
          -- where the adverb's slant, hanging from the junction, comes
          -- within 70 of it.
          faultsOf [ ink "a" (-300) 1100 ] adverbAtJunction
            `shouldEqual` Right []
    it "spaces a coordination's slants 4143 apart, with no descenders"
      $ deferred \_ →
          map hangingXs (drawnWith [] (subjectWith coordinated))
            `shouldEqual` Right [ whole 400, whole 4543, whole 8711 ]
    it "moves a coordination whole when only its second slant meets a g"
      $ deferred \_ → do
          -- The fifth x is a g, its box from 4240 to 5200, under the
          -- second slant at 4543 alone. The coordination moves whole until
          -- that slant stands at 5200 + 133 = 5333, the first at 1190. The
          -- last g, from 10000 to 10960, lies where the fit puts "o",
          -- which must clear it too.
          map (Array.take 2 <<< hangingXs)
            (drawnWith gInk (subjectWith coordinated))
            `shouldEqual` Right [ whole 1190, whole 5333 ]
          faultsOf gInk (subjectWith coordinated) `shouldEqual` Right []
    it "clears a deep g with a coordination's slants below its dashed line"
      $ deferred \_ →
          -- g's box runs from 6160 to 7120 and 5000 down. The upper
          -- slants clear it; the second's continuation below the dashed
          -- line would cross it where the coordination is not moved.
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
  wide = [ ink "g" (-1000) 2000 ]
  within = phraseWith "xxgx" [ "m", "n" ] []
  grownBy line = map (line.end - _) (Array.last line.slants)

-- | "v" with "in xxg", "m" and "n" hanging from the object.
phraseOnVerb ∷ Diagram
phraseOnVerb = phraseWith "xxg" [ "m", "n" ] []

-- | "v" with "in ab", "n" modifying "ab" and "m" the whole phrase.
withModifiedObject ∷ Diagram
withModifiedObject = phraseWith "ab" [ "n" ]
  [ Slant { role: Secondary, word: "m", dependents: [] } ]

-- | "v" with "in" and the object given hanging from it, the object with
-- | the modifiers given and the whole phrase with the adverbs given.
phraseWith ∷ String → Array String → Array Branch → Diagram
phraseWith object modifiers adverbs = clause (slotOf "s" [])
  { words: NonEmptyArray.singleton "v"
  , branches:
      [ Phrase
          { role: Secondary
          , preposition: "in"
          , dependents: []
          , object: Plain (slotOf object modifiers)
          , phraseDependents: adverbs
          }
      ]
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
  []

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

-- | A clause whose subject is "xxxxgxxxxxg" with the branches given.
subjectWith ∷ Array Branch → Diagram
subjectWith branches = clause
  { words: NonEmptyArray.singleton "xxxxgxxxxxg"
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
