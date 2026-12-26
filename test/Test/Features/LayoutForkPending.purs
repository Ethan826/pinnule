-- | Compare the structural choice with pending entries on measured parts.
module Test.Features.LayoutForkPending (forkPendingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Diagram
  ( Apposition(..)
  , Baseline
  , Branch(..)
  , Diagram(..)
  , Divider(..)
  , Fork
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Primitive (directionY)
import Features.Layout.Branch (partFragment)
import Features.Layout.ForkPending (conjunctsHoldClauses)
import Features.Notation.Slants (gapWith)
import Test.Deferred (deferred)
import Test.ForkReading (joinersOf, labelNamed, upperOpeningCorners, xOf, yOf)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (checkedStyle, drawnDiagram, fixtureSettings)
import JS.BigInt as BigInt
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

forkPendingSpec ∷ Spec Unit
forkPendingSpec = describe "clauses pending on the parts of an opening fork" do
  for_ cases check
  for_ nests checkNest
  it "reduces the kept room and apex when the conjunction is x" $ deferred \_ →
    map keptGeometry [ "(and)", understoodText unit ] `shouldEqual`
      map (Right <<< Just)
        [ map BigInt.fromInt [ 5152, 3757 ], map BigInt.fromInt [ 1856, 2317 ] ]
  it "keeps a both-sided predicate when an object holds a pending clause"
    $ deferred \_ →
        bothSidedFrame Nothing `shouldEqual`
          Right { openingCorners: 1, direction: Just (-1) }
  it "keeps the correlative's direction when an object also holds a clause"
    $ deferred \_ →
        bothSidedFrame (Just "both") `shouldEqual`
          Right { openingCorners: 1, direction: Just 1 }
  where
  check (Tuple name (Tuple fork expected)) = it name $ deferred \_ →
    observed fork `shouldEqual` Right { walked: expected, measured: expected }
  checkNest (Tuple name forks) = it name $ deferred \_ →
    map observed forks `shouldEqual`
      map expectedNest [ false, true, false, true ]
  expectedNest clausePending = Right
    { walked: clausePending, measured: clausePending }
  understoodText _ =
    (gapWith (const bare.first) { joiner: Understood "and", item: unit }).joiner

-- The last tine's relative clause keeps the old frame. The 4800- and
-- 960-unit labels need 350 more for the lines and hair. The long room
-- rounds from 5150 to 5152. With x, the word below needs 1680 + 75 + 100
-- from the line above, rounded to 1856. Both labels are centered, so
-- their tops are at -2400 or -480.
-- The label's far edge is 138 + 1600 from the dash. The apex must be
-- another ceil((6 × 2400 + 1750) / 8) or ceil((6 × 480 + 1750) / 8)
-- beyond that edge to clear the heavy arm.
keptGeometry ∷ String → Either String (Maybe (Array BigInt.BigInt))
keptGeometry text = readGeometry <$> drawnDiagram fixtureSettings diagram
  where
  diagram = ClauseDiagram { role: Primary, first: Forked fork, rest: [] }
  fork = bare
    { rest = NonEmptyArray.singleton
        { joiner: text, conjunct: { first: withClause, rest: [] } }
    }
  readGeometry drawing = do
    label ← labelNamed text drawing
    joiner ← Array.find (beside label.start) (joinersOf drawing)
    arm ← Array.find (atHeight joiner.from) (upperOpeningCorners drawing)
    pure [ yOf joiner.to - yOf joiner.from, xOf joiner.from - xOf arm.from ]
  beside start joiner = xOf joiner.from - xOf start == BigInt.fromInt 458
  atHeight start arm = yOf arm.corner == yOf start

bothSidedFrame
  ∷ Maybe String
  → Either String { openingCorners ∷ Int, direction ∷ Maybe Int }
bothSidedFrame correlative = facts <$> drawnDiagram fixtureSettings diagram
  where
  diagram = ClauseDiagram
    { role: Primary
    , first: Plain (slotOf "we" [])
    , rest: [ { divider: SubjectPredicate Primary, slot: Forked fork } ]
    }
  fork = bare
    { first = { first: slotOf "hear" [], rest: [] }
    , sides = OpeningAndClosing
    , correlative = correlative
    , rest = NonEmptyArray.singleton { joiner: "or", conjunct: last }
    }
  last =
    { first: slotOf "visit" []
    , rest: [ { divider: DirectObject Primary, slot: Plain withClause } ]
    }
  facts drawing =
    { openingCorners: Array.length (upperOpeningCorners drawing)
    , direction: directionY <<< _.direction <$> labelNamed "or" drawing
    }

-- Each generated nest puts a clause on the inner conjunct, on its shared
-- phrase, on neither, or on both. Only the shared phrase reaches the outer
-- conjunct. At every depth the positive cases must still measure a clause.
nests ∷ Array (Tuple String (Array Fork))
nests = do
  Tuple route wrap ← routes
  depth ← [ 0, 1, 2, 3 ]
  pure (Tuple (route <> " at phrase depth " <> show depth) (build wrap depth))
  where
  build wrap depth = do
    inner ← [ bare, bare { first = { first: withClause, rest: [] } } ]
    shared ← [ [], [ phrase (Plain withClause) ] ]
    pure (wrap (nested depth (Forked (inner { shared = shared }))))
  nested depth part = Array.foldl layer part (Array.replicate depth unit)
  layer part _ = Plain ((slotOf "districts" []) { branches = [ phrase part ] })
  routes =
    [ Tuple "object of a both-sided predicate" objectFork
    , Tuple "second conjunct's phrase object" phraseFork
    , Tuple "compound apposition on the first conjunct" appositiveFork
    ]
  objectFork part = bare
    { sides = OpeningAndClosing
    , first = bare.first
        { rest = [ { divider: DirectObject Primary, slot: part } ] }
    }
  phraseFork part = bare
    { rest = NonEmptyArray.singleton
        { joiner: "or", conjunct: { first: withPhrase part, rest: [] } }
    }
  appositiveFork part = bare
    { first = { first: annotated part, rest: [] } }
  annotated part = (slotOf "cities" [])
    { appositive = Just (CompoundApposition (bare { shared = [ phrase part ] }))
    }
  withPhrase part = (slotOf "districts" []) { branches = [ phrase part ] }

observed ∷ Fork → Either String { walked ∷ Boolean, measured ∷ Boolean }
observed fork = do
  style ← checkedStyle fixtureSettings
  parts ← lmap show (traverse (partFragment style fork.role) allParts)
  pure
    { walked: conjunctsHoldClauses fork
    , measured: Array.any (not <<< Array.null <<< _.fragment.pending) parts
    }
  where
  conjuncts = Array.cons fork.first
    (map _.conjunct (NonEmptyArray.toArray fork.rest))
  partsOf conjunct = Array.cons (Plain conjunct.first)
    (map _.slot conjunct.rest)
  allParts = Array.concatMap partsOf conjuncts

cases ∷ Array (Tuple String (Tuple Fork Boolean))
cases =
  [ example "counts a clause on the first word" own true
  , example "counts a clause on a direct object" (withPart object) true
  , example "counts a clause on a complement" (withPart complement) true
  , example "counts an object clause before a both-sided fork solves"
      ((withPart object) { sides = OpeningAndClosing })
      true
  , example "counts a clause two phrases down" (withBranches [ deep ]) true
  , example "leaves an inner fork's conjuncts to the inner fork"
      (withPart (object { slot = Forked own }))
      false
  , example "counts an inner fork's shared phrase"
      (withPart (object { slot = Forked shared }))
      true
  , example "leaves the fork's own shared phrases for the enclosing line"
      shared
      false
  , example "counts the compound appositive's shared phrase"
      (bare { first = { first: withAppositive, rest: [] } })
      true
  , example "finds the clause before choosing the correlative frame"
      (own { correlative = Just "both" })
      true
  ]
  where
  example name fork expected = Tuple name (Tuple fork expected)
  own = bare { first = { first: withClause, rest: [] } }
  object = { divider: DirectObject Primary, slot: Plain withClause }
  complement = object { divider = Complement Primary }
  shared = bare { shared = [ phrase (Plain withClause) ] }
  deep = phrase (Plain (with "bridges" [ phrase (Plain withClause) ]))
  withAppositive = (slotOf "cities" [])
    { appositive = Just (CompoundApposition shared) }
  withPart continuation = bare
    { first = bare.first { rest = [ continuation ] } }
  withBranches branches = bare
    { first = { first: with "roads" branches, rest: [] } }
  with word branches = (slotOf word []) { branches = branches }

bare ∷ Fork
bare =
  { role: Primary
  , joinerRole: Connector
  , sides: Opening
  , first: conjunct "roads"
  , rest: NonEmptyArray.singleton { joiner: "and", conjunct: conjunct "lanes" }
  , correlative: Nothing
  , shared: []
  }
  where
  conjunct word = { first: slotOf word [], rest: [] }

withClause ∷ Slot
withClause = (slotOf "towns" []) { clauses = [ clause ] }

clause ∷ Baseline
clause =
  { role: Secondary
  , first: Plain ((slotOf "that" []) { port = LineEnd })
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotOf "grew" []) }
      ]
  }

phrase ∷ Part → Branch
phrase object = Phrase
  { role: Secondary
  , preposition: "in"
  , dependents: []
  , object
  , phraseDependents: []
  }
