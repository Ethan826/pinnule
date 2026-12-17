-- | A coordination of phrases in the object of a phrase that is itself
-- | among coordinated phrases (P2-T04b review rounds 3 and 4, F2): "She
-- | came to the hero from a strange land and of a strange parentage and
-- | with gifts.", C14's coordination on "hero"; and the same with "hero"
-- | the first noun of a compound object, "the hero ... and the heroine".
-- | The coordination on "came" scans for its phrases' least depth, and
-- | lowers its first; the nested one hangs each phrase but its last below
-- | all to its right (owner ruling R1 of the continuation): the top of
-- | its object, a slot that rises nothing, so the top of its words, the
-- | text gap and the ascent above its line, lies a band and an em / 16
-- | below the lowest point of the conjuncts to its right.
-- |
-- | The rule is checked on the drawing directly (continuation round 2,
-- | F5), not by laying the nested coordination out again. Its conjuncts
-- | hang from one height: the point where its first slant leaves "hero"'s
-- | line in the drawing, the attachment its dashed line is recorded with,
-- | moved down the slant to the dashed line's lattice point. The first
-- | phrase's line lies there plus 4 units for each step the drawing
-- | records for its junction; the last conjunct, which nothing lowers, is
-- | hung alone from that height at the step the drawing records for it,
-- | and its lowest point taken.
module Test.CoordinatedNested
  ( Nested
  , nestedLaid
  , nested
  , nestedInCompound
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, note)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch(..)
  , CoordinationBranch
  , Diagram(..)
  , Part(..)
  )
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , maxCorner
  , negateUnits
  , times
  )
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Modifier (PrepPhrase(..))
import Features.Layout.Branch (conjunctHang)
import Features.Layout.CoordinationSpacing (hangingSteps, lineDepth, marginsOf)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Leg (Support(..))
import Features.Layout.Precision (Precision(..), coordinationConjuncts)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , textGapFor
  )
import Domain.Slope (modifierDimensions)
import Features.Notation (diagrams)
import Test.Analyses
  ( adjective
  , analysisOf
  , clauseOf
  , phrase
  , validated
  , verb
  )
import Test.Compounds (conjunction, coordinatedOf, nominalOf)
import Test.CoordinatedAnalyses (nounsCoordinated, verbsCoordinated)
import Test.CoordinatedContext (contextOf, hangingOf)
import Test.CoordinatedScan (scanSpans)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase, the)

-- | Whether the outer phrase is lowered, how far the top of the nested
-- | coordination's first object lies below the lowest point of the
-- | conjunct to its right, and how far the rule asks: a band and an
-- | em / 16.
type Nested =
  { lowered ∷ Boolean
  , below ∷ Units
  , required ∷ Units
  }

-- | What the sentence's layout shows of its nested coordination.
nestedLaid ∷ Style → Analysis → Either String Nested
nestedLaid style analysis = do
  outer ← outerCoordination analysis
  inner ← note "no coordination on the first object's first noun"
    (innerOf outer)
  context ← contextOf style (hangingOf outer) outer
  spans ← scanSpans style outer
  attachment ← note "no dashed line of the nested coordination"
    (innerAttachment context.drawn)
  let
    conjuncts = coordinationConjuncts inner
    count = Array.length conjuncts
    steps = Array.slice 1 (1 + count) context.drawn.junctions
    hanging = conjunctsHanging style inner
      ((hangingOf outer) { attachment = attachment })
  first ← note "no step for the first nested phrase" (Array.head steps)
  lastStep ← note "no step for the last nested phrase" (Array.last steps)
  lastConjunct ← note "no last nested conjunct" (Array.last conjuncts)
  last ← lmap show
    (conjunctHang (Exact [ lastStep ]) style 0 Nothing hanging lastConjunct)
  pure
    { lowered: map (_ > 0) spans == [ true ]
    , below: wordsTop style hanging first <> negateUnits (bottomOf last)
    , required: (settingsOf style).bandHeight
        <> sixteenthOfEm (settingsOf style)
    }

-- | Where the coordination's conjuncts hang from: its attachment moved
-- | down the slant to its dashed line's lattice point.
conjunctsHanging ∷ Style → CoordinationBranch → Hanging → Hanging
conjunctsHanging style coordination hanging =
  hanging
    { attachment = displace hanging.attachment down, support = UnderDash edge }
  where
  margins = marginsOf style hanging.role coordination.joinerRole
  steps = hangingSteps margins
  edge = lineDepth margins <> margins.halfConnector
    <> negateUnits (times modifierDimensions.fall steps)
  down = Offset
    { x: times modifierDimensions.run steps
    , y: times modifierDimensions.fall steps
    }

-- | The top of the words on the line of a phrase hung from the point
-- | given with its junction the steps given down its slant.
wordsTop ∷ Style → Hanging → Units → Units
wordsTop style hanging steps = yOf hanging.attachment
  <> times modifierDimensions.fall steps
  <> negateUnits (textGapFor style hanging.role <> (fontOf style).ascent)

bottomOf ∷ Fragment → Units
bottomOf fragment = yOf (maxCorner fragment.bounds)

yOf ∷ Point → Units
yOf (Point point) = point.y

-- | The coordination on "came".
outerCoordination ∷ Analysis → Either String CoordinationBranch
outerCoordination analysis = do
  valid ← lmap show (validated analysis)
  let ClauseDiagram baseline = NonEmptyArray.head (diagrams valid)
  note "no coordination"
    (Array.findMap coordinationOf (Array.concatMap branchesOf baseline.rest))
  where
  branchesOf item = slotBranches item.slot

-- | The coordination on the first noun of the object of the first
-- | conjunct, a phrase.
innerOf ∷ CoordinationBranch → Maybe CoordinationBranch
innerOf outer = case outer.first of
  Phrase found → Array.findMap coordinationOf (slotBranches found.object)
  _ → Nothing

-- | The branches of a part's first noun: a slot's, or the first slot of
-- | a fork's first conjunct.
slotBranches ∷ Part → Array Branch
slotBranches part = case part of
  Plain slot → slot.branches
  Forked fork → fork.first.first.branches

coordinationOf ∷ Branch → Maybe CoordinationBranch
coordinationOf branch = case branch of
  Coordination coordination → Just coordination
  _ → Nothing

-- | Where the nested coordination's first slant starts in the outer
-- | coordination's drawing, hung from the origin: the start of the first
-- | slant recorded with a dashed line that is not the outer's own.
innerAttachment ∷ Fragment → Maybe Point
innerAttachment drawn = Array.findMap nestedStart drawn.crossings
  where
  outerStart = Array.last drawn.crossings >>= firstStart
  firstStart crossing = _.from <$> Array.head crossing.slants
  nestedStart crossing = case firstStart crossing of
    Just start | Just start /= outerStart → Just start
    _ → Nothing

-- | "She came to the hero from a strange land and of a strange parentage
-- | and with gifts."
nested ∷ Analysis
nested = cameWith sentence (prepPhrase "to" hero)
  where
  sentence = "She came to the hero from a strange land and of a strange "
    <> "parentage and with gifts."

-- | "She came to the hero from a strange land and of a strange parentage
-- | and the heroine and with gifts.": "hero" the first noun of a compound
-- | object (review round 4, F2).
nestedInCompound ∷ Analysis
nestedInCompound = cameWith sentence toBoth
  where
  sentence = "She came to the hero from a strange land and of a strange "
    <> "parentage and the heroine and with gifts."
  toBoth = PrepPhrase
    { preposition: { word: "to", modifiers: [] }
    , object: nominalOf
        ( coordinatedOf Nothing hero
            (NonEmptyArray.singleton (conjunction "and" heroine))
        )
        []
    , phraseModifiers: []
    }
  heroine = phrase "heroine" [ the "the" ]

-- | "She came" with the phrase given and "with gifts" coordinated on
-- | "came".
cameWith ∷ String → PrepPhrase → Analysis
cameWith sentence toHero = analysisOf sentence [] clause
  where
  clause = clauseOf (phrase "She" []) (verb "came" []) Nothing
    [ verbsCoordinated (onVerb toHero)
        (NonEmptyArray.singleton (conjunction "and" (onVerb withGifts)))
    ]
  withGifts = prepPhrase "with" (phrase "gifts" [])

-- | "the hero" with C14's coordinated phrases.
hero ∷ NounPhrase
hero = phrase "hero" [ the "the", coordinated ]
  where
  coordinated = nounsCoordinated (onNoun (prepPhrase "from" (strange "land")))
    ( NonEmptyArray.singleton
        (conjunction "and" (onNoun (prepPhrase "of" (strange "parentage"))))
    )

-- | A noun with "a" and "strange".
strange ∷ String → NounPhrase
strange noun = phrase noun [ the "a", adjective "strange" ]
