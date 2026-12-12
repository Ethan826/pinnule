-- | Which refusal of a relative word wins where several apply (P3-T02b's
-- | rulings R9 and R11, P3-T02c ruling 3): outside any relative clause it
-- | belongs in one (`Features.Validate` words that), then a word in joined
-- | phrases is refused as joined (R9), then one inside an appositive as
-- | not drawn there, then one inside a conjunct of a compound part as in
-- | a compound part (R11), and only then a relative possessive or adverb
-- | where it stands. That is the order for a relative possessive or
-- | adverb (correction 4, F2), found apart from a pronoun for it
-- | (`JoinedModifier`, `ApartModifier`, `CompoundModifier`); a relative
-- | pronoun inside an appositive keeps P3-T02b's refusal there, wherever
-- | the appositive stands. Each function here takes what was found inside the
-- | place it names and gives what is found there, so `Domain.Grammar.
-- | RelativeWords` applies them as it walks out; and the head of a
-- | possessive, where "whose" written there is told how to be written.
module Domain.Grammar.RelativePrecedence
  ( joinedWord
  , apartWord
  , compoundWord
  , possessiveHeadPlaces
  , isWhose
  ) where

import Prelude

import Data.Array as Array
import Data.String (toLower)
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.RelativePlace
  ( Found(..)
  , HeadPlace
  , Place
  , headPlaces
  )

-- | The word "whose", however it is written.
whoseWord ∷ String
whoseWord = "whose"

-- | What a later refusal replaces: a word admitted, or refused only as
-- | in a compound part.
replacedByJoined ∷ Array Found
replacedByJoined = [ AdmittedWord, CompoundWord ]

-- | What R11 replaces: a word admitted.
replacedByCompound ∷ Array Found
replacedByCompound = [ AdmittedWord ]

-- | A relative possessive or adverb refused only by P3-T02c's own
-- | refusals, which every refusal here replaces; "whose" written at a
-- | possessive's head among them, so that it takes their precedence
-- | (correction 5, F2).
ownRefusals ∷ Array Found
ownRefusals = [ StrayWhose, CompoundAdverb, PossessiveWhose ]

-- | "whose" written at a possessive's head.
whoseHead ∷ Array Place
whoseHead = [ { path: "head.relative", found: PossessiveWhose } ]

-- | What the head of an appositive or a possessive admits: no relative
-- | word and no understood noun.
apartHead ∷ HeadPlace
apartHead = { word: StrayWord, antecedent: false }

-- | A relative word an item of coordinated modifiers holds, at any depth
-- | outside the relative clauses nested in it, found joined (owner ruling
-- | R9); a relative possessive or adverb there likewise, whatever refused
-- | it inside but belonging in a relative clause, an appositive's refusal
-- | included; anything else as found.
joinedWord ∷ Place → Place
joinedWord = replaced replacedByJoined JoinedWord
  <<< replaced (ownRefusals <> [ ApartModifier, CompoundModifier ])
    JoinedModifier

-- | A relative pronoun inside an appositive, found where none is drawn
-- | yet, whatever else refused it inside (P3-T02b); a relative possessive
-- | or adverb likewise, unless found joined, which wins (R9).
apartWord ∷ Place → Place
apartWord = replaced ([ JoinedWord ] <> replacedByJoined) StrayWord
  <<< replaced (ownRefusals <> [ CompoundModifier ]) ApartModifier

-- | A relative word a conjunct of a compound part holds, at any depth
-- | outside the relative clauses nested in it, found in a compound part
-- | (owner ruling R11); one found joined or apart stays so.
compoundWord ∷ Place → Place
compoundWord = replaced replacedByCompound CompoundWord
  <<< replaced ownRefusals CompoundModifier

-- | A possessive's head: "whose" written there, found as written in the
-- | wrong place; any other relative word, or an understood head, where
-- | none is drawn yet.
possessiveHeadPlaces ∷ Head → Array Place
possessiveHeadPlaces head = case head of
  Relative word
    | isWhose word → whoseHead
  _ → headPlaces apartHead head

-- | Whether the word is "whose", however it is written.
isWhose ∷ String → Boolean
isWhose word = toLower word == whoseWord

-- | The place found as given if what was found is among those given.
replaced ∷ Array Found → Found → Place → Place
replaced among found place
  | Array.elem place.found among = place { found = found }
  | otherwise = place
