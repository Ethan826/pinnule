-- | The depth limit carried across a relative clause (P3-T02b): entering
-- | one is a level, as entering a phrase's object is, and nothing inside
-- | resets the count. A chain of relative clauses, each inside the last,
-- | turns through the clause's subject, its object, its complement and a
-- | phrase on its verb in turn (the phrase a level of its own); with 32
-- | levels below the first modifier it decodes to the tree built by hand,
-- | with 33 the deepest modifier is refused unread, with the existing
-- | message, once.
module Test.Format.AnalysisRelativeDepth
  ( analysisRelativeDepthSpec
  , Route
  , clauseJson
  , linksTo
  , pathOf
  , sentence
  , who
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String (joinWith)
import Domain.Grammar (Analysis, ComplementedPart)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (Nominal, NounModifier)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , nounPhrase
  , partOf
  , phraseOn
  , single
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | Where a clause of the chain holds the next: the noun it is on.
data Route = Subject | Object | Complement | VerbPhrase

derive instance Eq Route

-- | A chain's links, each a relative clause, with the depth of the
-- | modifiers on its route's noun: the first link is the subject's
-- | modifier, at depth 0.
type Link = { route ∷ Route, below ∷ Int }

-- | The links laid so far, and how deep they reach.
type Laying = { index ∷ Int, reached ∷ Int, links ∷ Array Link }

-- | The routes in turn, from the first clause down.
routes ∷ Array Route
routes = [ Subject, Object, Complement, VerbPhrase ]

sentence ∷ String
sentence = "Dogs bark."

who ∷ String
who = "{\"head\":{\"relative\":\"who\"}}"

analysisRelativeDepthSpec ∷ Spec Unit
analysisRelativeDepthSpec =
  describe "Format.Analysis, the depth limit across relative clauses" do
    it "decodes a mixed chain 32 levels deep to the tree built by hand"
      $ deferred \_ →
          decodedAnalysis (documentOf (linksTo 32))
            `shouldEqual` pure (analysisOfChain (linksTo 32))
    it "refuses the chain 33 deep at its deepest modifier, once"
      $ deferred \_ →
          decodedAnalysis (documentOf (linksTo 33)) `shouldEqual` refused
            { path: pathOf (linksTo 33)
            , expected: "modifiers nested at most 32 deep"
            , found: "nested deeper than 32"
            }
            []
    it "passes every route on its way down, the phrase among them"
      $ deferred \_ →
          { routes: Array.length (Array.nubEq (map _.route (linksTo 33)))
          , deepest: map _.below (Array.takeEnd 3 (linksTo 33))
          }
            `shouldEqual` { routes: 4, deepest: [ 32, 33, 34 ] }

-- | How many levels a route takes: a phrase on the verb takes its own.
levelsOf ∷ Route → Int
levelsOf VerbPhrase = 2
levelsOf _ = 1

-- | The links of a chain whose deepest modifier, its last link, lies
-- | `levels` levels below the first: the routes in turn, a phrase's two
-- | levels taken only where both fit, then the last link, which holds
-- | nothing.
linksTo ∷ Int → Array Link
linksTo levels = laid { index: 0, reached: 0, links: [] }
  where
  laid laying
    | laying.reached >= levels = finished laying
    | otherwise = laid (stepped levels laying)

-- | The links with the last, which holds nothing.
finished ∷ Laying → Array Link
finished laying =
  Array.snoc laying.links { route: Subject, below: laying.reached + 1 }

-- | The links with the next route's, a phrase's taken only if it fits.
stepped ∷ Int → Laying → Laying
stepped levels laying =
  { index: laying.index + 1
  , reached: below
  , links: Array.snoc laying.links { route, below }
  }
  where
  route = landing (levels - laying.reached) (routeAt laying.index)
  below = laying.reached + levelsOf route

routeAt ∷ Int → Route
routeAt index = fromMaybe Subject
  (Array.index routes (index `mod` Array.length routes))

-- | The route, or the subject's where the route's levels do not fit.
landing ∷ Int → Route → Route
landing left route
  | levelsOf route > left = Subject
  | otherwise = route

-- | The document: "Dogs" whose first modifier is the chain's first
-- | clause.
documentOf ∷ Array Link → String
documentOf links = "{\"format\":2,\"sentence\":" <> show sentence
  <> ",\"alternatives\":[{\"subject\":{\"head\":{\"noun\":\"Dogs\"},"
  <> "\"modifiers\":["
  <> chainJson links
  <> "]},\"predicate\":{\"verb\":{\"words\":[\"bark\"]}}}]}"

-- | The chain's first clause as a modifier, the rest inside it; the last
-- | clause holds none.
chainJson ∷ Array Link → String
chainJson links = maybe "" linkJson (Array.uncons links)
  where
  linkJson { head, tail } = "{\"relativeClause\":"
    <> clauseJson head.route (chainJson tail)
    <> "}"

-- | One clause of the chain, holding the next on the route's noun.
clauseJson ∷ Route → String → String
clauseJson route inner = "{\"subject\":" <> subjectJson route inner
  <> ",\"predicate\":{"
  <> predicateJson route inner
  <> "}}"

subjectJson ∷ Route → String → String
subjectJson route inner = case route of
  Subject → nounJson inner
  _ → who

predicateJson ∷ Route → String → String
predicateJson route inner = case route of
  Subject → objectJson "{\"head\":{\"relative\":\"whom\"}}"
  Object → objectJson (nounJson inner)
  Complement → complementJson inner
  VerbPhrase → phraseJson inner

objectJson ∷ String → String
objectJson object = verbJson "saw" "" <> ",\"directObject\":" <> object

complementJson ∷ String → String
complementJson inner = verbJson "was" "" <> ",\"subjectiveComplement\":"
  <> nounJson inner

phraseJson ∷ String → String
phraseJson inner = verbJson "sat"
  ( "{\"phrase\":{\"preposition\":\"near\",\"object\":" <> nounJson inner
      <> "}}"
  )

nounJson ∷ String → String
nounJson modifiers = "{\"head\":{\"noun\":\"man\"},\"modifiers\":["
  <> modifiers
  <> "]}"

verbJson ∷ String → String → String
verbJson verb modifiers = "\"verb\":{\"words\":[\"" <> verb
  <> "\"],\"modifiers\":["
  <> modifiers
  <> "]}"

-- | The same chain as the analysis holds it.
analysisOfChain ∷ Array Link → Analysis
analysisOfChain links = analysisOf sentence
  ( clauseOf (single (Noun "Dogs") (chainOf links))
      (partOf [ "bark" ] [] Nothing Nothing)
  )

chainOf ∷ Array Link → Array NounModifier
chainOf links = maybe [] linkOf (Array.uncons links)
  where
  linkOf { head, tail } = [ clauseOn (clauseFor head.route (chainOf tail)) ]
  clauseFor route inner =
    clauseOf (subjectOf route inner) (partFor route inner)

subjectOf ∷ Route → Array NounModifier → Nominal
subjectOf route inner = case route of
  Subject → man inner
  _ → single (Relative "who") []

partFor ∷ Route → Array NounModifier → ComplementedPart
partFor route inner = case route of
  Subject → sawPart whom
  Object → sawPart (man inner)
  Complement → wasPart (manComplement inner)
  VerbPhrase → satPart (man inner)
  where
  whom = single (Relative "whom") []

sawPart ∷ Nominal → ComplementedPart
sawPart object = partOf [ "saw" ] [] (Just object) Nothing

wasPart ∷ Complement → ComplementedPart
wasPart complement = partOf [ "was" ] [] Nothing (Just complement)

satPart ∷ Nominal → ComplementedPart
satPart object = partOf [ "sat" ] [ phraseOn "near" object ] Nothing Nothing

man ∷ Array NounModifier → Nominal
man = single (Noun "man")

manComplement ∷ Array NounModifier → Complement
manComplement inner =
  Subjective (Single (NounAttribute (nounPhrase (Noun "man") inner)))

-- | The path of the chain's deepest modifier: through each clause's route
-- | to the next.
pathOf ∷ Array Link → String
pathOf links = "alternatives[0].subject.modifiers[0]"
  <> joinWith "" (map stepOf (Array.dropEnd 1 links))
  where
  stepOf link = ".relativeClause" <> routePath link.route <> ".modifiers[0]"

routePath ∷ Route → String
routePath route = case route of
  Subject → ".subject"
  Object → ".predicate.directObject"
  Complement → ".predicate.subjectiveComplement"
  VerbPhrase → ".predicate.verb.modifiers[0].phrase.object"
