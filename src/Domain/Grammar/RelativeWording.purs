-- | The wording of each refusal of a relative word or a relative clause
-- | (P3-T02b ruling 3), defined once: the decoder reports it at the path
-- | of the offending value (`Format.Analysis.Relative`), and the command
-- | line words validation's refusals of an analysis built in code with it
-- | (`Program.Wording`).
module Domain.Grammar.RelativeWording
  ( twoOnOneAntecedent
  , joinedClauses
  , clauseOnAppositive
  , relativeWordHere
  , relativeWordJoined
  , relativeWordCompound
  , clauseOnCompound
  , needsOneRelative
  , hasOneRelative
  , belongsInClause
  , understoodHere
  , clauseHere
  , misplacedWording
  ) where

import Domain.Grammar.RelativeWords (Found(..))

twoOnOneAntecedent ∷ String
twoOnOneAntecedent = "two relative clauses on one antecedent are not drawn yet"

joinedClauses ∷ String
joinedClauses = "joined relative clauses are not drawn yet"

clauseOnAppositive ∷ String
clauseOnAppositive = "a relative clause on an appositive is not drawn yet"

relativeWordHere ∷ String
relativeWordHere = "a relative word here is not drawn yet"

-- | A relative word in a phrase that is an item of coordinated modifiers,
-- | a verb's or a noun's, at any depth inside it (owner ruling R9): its
-- | port's line would run on into the items after it.
relativeWordJoined ∷ String
relativeWordJoined = "a relative word in joined phrases is not drawn yet"

-- | A relative word anywhere inside a conjunct of a compound nominal or
-- | of compound attributes, in any slot of the relative clause (owner
-- | ruling R11, widening R10): its port's line would run on into the
-- | fork.
relativeWordCompound ∷ String
relativeWordCompound = "a relative word in a compound part is not drawn yet"

clauseOnCompound ∷ String
clauseOnCompound =
  "a relative clause on a compound antecedent is not drawn yet"

needsOneRelative ∷ String
needsOneRelative = "a relative clause needs one relative word"

hasOneRelative ∷ String
hasOneRelative = "a relative clause has one relative word"

belongsInClause ∷ String
belongsInClause = "a relative word belongs in a relative clause"

understoodHere ∷ String
understoodHere = "an understood word here is not drawn yet"

-- | What validation says of a relative clause built in code where none
-- | is drawn yet; the decoder names the place more closely.
clauseHere ∷ String
clauseHere = "a relative clause here is not drawn yet"

-- | Why validation refuses what it found in the sentence's own clause,
-- | where a relative word in joined phrases or in a compound part belongs
-- | in a relative clause first, as the decoder says.
misplacedWording ∷ Found → String
misplacedWording found = case found of
  AdmittedWord → belongsInClause
  JoinedWord → belongsInClause
  CompoundWord → belongsInClause
  StrayWord → relativeWordHere
  StrayClause → clauseHere
  StrayUnderstood → understoodHere
