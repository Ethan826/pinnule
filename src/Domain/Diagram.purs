-- | Reed–Kellogg notation as structure, with no coordinates (notation
-- | reference, sections 2.1 to 2.8, 2.13, 2.14 and 2.19). Layout turns
-- | it into primitives; nothing here knows grammar.
module Domain.Diagram
  ( Diagram(..)
  , Baseline
  , Continuation
  , Part(..)
  , Slot
  , SlotAppositive
  , Apposition(..)
  , Fork
  , Conjunct
  , Branch(..)
  , SlantBranch
  , PhraseBranch
  , CoordinationBranch
  , module Exports
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Maybe (Maybe)
import Domain.Diagram.Divider (Divider)
import Domain.Diagram.Divider (Divider(..)) as Exports
import Domain.Diagram.Role (Role)
import Domain.Diagram.Role (Role(..)) as Exports
import Domain.Diagram.Sides (Sides)
import Domain.Diagram.Sides (Sides(..), opens, closes) as Exports

-- | A whole diagram: one clause on its baseline.
data Diagram
  -- | The diagram of one simple clause, on its baseline: "Love conquers."
  -- | (notation reference, section 2.1).
  = ClauseDiagram Baseline

derive instance Eq Diagram

instance Show Diagram where
  show (ClauseDiagram baseline) = "(ClauseDiagram " <> show baseline <> ")"

-- | A horizontal line: a first slot, then each further slot behind its
-- | divider, so dividers and slots alternate by construction; the
-- | clause's, or a relative clause's below it (P3-T02b ruling 4).
type Baseline =
  { -- | How heavy the baseline and its dividers are drawn: `Primary`
    -- | under "Love conquers." (notation reference, section 2, "Line
    -- | weight"); `Secondary` under a relative clause (P3-T02b ruling 4).
    role ∷ Role
  , -- | The first stretch of the baseline, the subject's: "Love" in "Love
    -- | conquers." (section 2.1).
    first ∷ Part
  , -- | Each later stretch behind its divider: "conquers" in "Love
    -- | conquers.", and "writing" in "Clear thinking makes clear
    -- | writing." (sections 2.2 and 2.3).
    rest ∷ Array Continuation
  }

-- | A divider and the stretch of baseline after it.
type Continuation =
  { -- | The vertical line before the stretch: the one before "conquers" in
    -- | "Love conquers." (notation reference, sections 2.2 and 2.3).
    divider ∷ Divider
  , -- | What fills the stretch after the divider: "conquers" in the same
    -- | sentence (section 2.1), or a fork, "study and recite" in "James
    -- | and John study and recite grammar and arithmetic." (2.13).
    slot ∷ Part
  }

-- | What fills a stretch of line: words with what hangs from them, or a
-- | fork of several lines (notation reference, sections 2.1 and 2.13).
data Part
  -- | One stretch: "Love" in "Love conquers." (section 2.1).
  = Plain Slot
  -- | A fork: "James and John" in "James and John study and recite
  -- | grammar and arithmetic." (section 2.13).
  | Forked Fork

derive instance Eq Part

instance Show Part where
  show part = case part of
    Plain slot → shownWith "Plain" (show slot)
    Forked fork → shownWith "Forked" (show fork)

-- | Conjunct lines stacked in source order, joined to the line they
-- | stand for by arms, with a dotted joiner carrying the conjunctions
-- | (notation reference, sections 2.13 and 2.14).
type Fork =
  { -- | How heavy the conjunct lines and the arms are drawn: `Primary`
    -- | for "James" and "John" in "James and John study." (section 2,
    -- | "Line weight").
    role ∷ Role
  , -- | How the joiner and a correlative's line are drawn: `Connector`,
    -- | dotted (section 2, "Line weight").
    joinerRole ∷ Role
  , -- | Which way the fork meets its line: a subject closes into the
    -- | divider, a predicate or an object opens after it (section 2.13).
    sides ∷ Sides
  , -- | The top conjunct: "James" in "James and John study." (2.13).
    first ∷ Conjunct
  , -- | Each later conjunct with the label of the gap before it, a
    -- | conjunction as written or an understood one in parentheses:
    -- | "and" and "John" in the same sentence; "(and)" before "sisters"
    -- | in "Anxious wives, sisters, and mothers wait." (2.13, owner
    -- | decision 8).
    rest ∷ NonEmptyArray { joiner ∷ String, conjunct ∷ Conjunct }
  , -- | The correlative, if there is one: "Both" in "Both friend and foe
    -- | applauded." (section 2.14).
    correlative ∷ Maybe String
  , -- | What hangs from the merged segment that stands for the whole
    -- | compound: "Every" in "Every stalk, bud, flower, and seed displays
    -- | a figure." (section 2.13).
    shared ∷ Array Branch
  }

-- | One conjunct's line: its first stretch and each later one behind its
-- | divider, as a baseline's: "keeps | side" in "The moon revolves, and
-- | keeps the same side toward us." (notation reference, section 2.13).
type Conjunct =
  { first ∷ Slot
  , rest ∷ Array Continuation
  }

-- | The words written on one stretch of baseline and the branches hanging
-- | from it, each in the order the analysis's author gave, which layout
-- | keeps (T02 rulings 6 and 8; validation compares words as multisets).
type Slot =
  { -- | The words written on the stretch: "is falling" in "The cold
    -- | November rain is falling." (notation reference, section 2.1).
    words ∷ NonEmptyArray String
  , -- | What hangs below the stretch: the slants for "The", "cold" and
    -- | "November" under "rain" in the same sentence (section 2.6).
    branches ∷ Array Branch
  , -- | The appositive after the words, if any: "disciple" after "John".
    appositive ∷ Maybe Apposition
  , -- | The clauses hung below, each on its own baseline, joined to a
    -- | point under the words by a dotted connector: "that touch pitch"
    -- | under "They" (section 2.19, P3-T02b ruling 4).
    clauses ∷ Array Baseline
  , -- | Whether the stretch holds the word its clause's connector meets,
    -- | at the stretch's right end: "that" in "that touch pitch" (2.19).
    port ∷ Boolean
  }

-- | An appositive's words, written in parentheses as one label, and the
-- | branches hanging under them (`Domain.Diagram.Appositive`).
type SlotAppositive = { words ∷ NonEmptyArray String, branches ∷ Array Branch }

-- | A simple appositive, or a compound one drawn as a fork (P2-T05b).
data Apposition = SimpleApposition SlotAppositive | CompoundApposition Fork

derive instance Eq Apposition

instance Show Apposition where
  show apposition = case apposition of
    SimpleApposition simple → shownWith "SimpleApposition" (show simple)
    CompoundApposition fork → shownWith "CompoundApposition" (show fork)

-- | What hangs below a line: a word on a slant with its own (2.6, 2.7),
-- | a phrase (2.8), or modifiers joined by conjunctions (2.13).
data Branch
  -- | A diagonal modifier line with its word: "cold" under "rain" in "The
  -- | cold November rain is falling." (notation reference, section 2.6).
  = Slant SlantBranch
  -- | A prepositional phrase: "upon the rapidity of vibration" under
  -- | "depends" in "The pitch of the musical note depends upon the
  -- | rapidity of vibration." (notation reference, section 2.8).
  | Phrase PhraseBranch
  -- | Coordinated modifiers side by side: "mental, moral, and muscular"
  -- | under "powers" in "The mental, moral, and muscular powers are
  -- | improved by use." (notation reference, section 2.13).
  | Coordination CoordinationBranch

derive instance Eq Branch

instance Show Branch where
  show branch = case branch of
    Slant slant → shownWith "Slant" (show slant)
    Phrase phrase → shownWith "Phrase" (show phrase)
    Coordination coordination →
      shownWith "Coordination" (show coordination)

-- | A modifier's word on its slant and the slants of the words that
-- | modify it (notation reference, sections 2.6 and 2.7).
type SlantBranch =
  { -- | How heavy the slant is drawn: `Secondary` (light) for "cold" in
    -- | "The cold November rain is falling." (notation reference, section
    -- | 2, "Line weight").
    role ∷ Role
  , -- | The word written along the slant: "cold" in the same sentence
    -- | (section 2.6).
    word ∷ String
  , -- | The slants of the words that modify this one, in the author's
    -- | order: "very" under "quietly" in "The leaves fall very quietly."
    -- | Each hangs parallel to this slant, on its lower left, from a short
    -- | level leg that leaves this slant partway down (section 2.7).
    dependents ∷ Array Branch
  }

-- | A preposition on a slant, its object on a horizontal leaving the
-- | slant, and the slants of the words that modify the preposition and
-- | the whole phrase (notation reference, sections 2.7 and 2.8).
type PhraseBranch =
  { -- | How heavy the phrase's slant, horizontal and legs are drawn:
    -- | `Secondary` for "upon" in "depends upon the rapidity of
    -- | vibration" (section 2, "Line weight").
    role ∷ Role
  , -- | The preposition, written along the slant: "upon" in the same
    -- | sentence (section 2.8).
    preposition ∷ String
  , -- | The slants of the words that modify the preposition alone: "just"
    -- | under "below" in "just below the Falls". Each hangs parallel to
    -- | the slant, on its lower left, from a short level leg that leaves
    -- | it partway down (section 2.7).
    dependents ∷ Array Branch
  , -- | The object's words and the branches hanging from them: "rapidity",
    -- | with "the" and "of vibration" below it, in the same sentence. They
    -- | stand on the horizontal as on a stretch of baseline (section 2.8);
    -- | a compound object opens as a fork from it (2.13).
    object ∷ Part
  , -- | The slants of the words that modify the whole phrase: "only" in
    -- | "only in the atmosphere of freedom". Each hangs below the junction,
    -- | parallel to the slant, the first from the junction itself, set off
    -- | as far as its word needs, each later one from a short level leg
    -- | (section 2.8, HL p. 33).
    phraseDependents ∷ Array Branch
  }

-- | Branches joined by conjunctions, each on its own slant from the same
-- | line, side by side in order, one dotted line crossing from the
-- | first's slant to the last's with each gap's label above it (notation
-- | reference, section 2.13; HL p. 39).
type CoordinationBranch =
  { -- | How heavy every conjunct's slant is drawn: `Secondary` for
    -- | "mental" in "The mental, moral, and muscular powers" (section 2).
    role ∷ Role
  , -- | How the line crossing the slants is drawn: `Connector`, dotted.
    joinerRole ∷ Role
  , -- | The first conjunct: "mental" in the same phrase (2.13).
    first ∷ Branch
  , -- | Each later conjunct with the label of the gap before it, as a
    -- | fork's: "(and)" and "moral", "and" and "muscular" (decision 8).
    rest ∷ NonEmptyArray { joiner ∷ String, branch ∷ Branch }
  }

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
