-- | How deep the mapping reads (P2-T06 review F2): as deep as a JSON v2
-- | document may nest, counted as the JSON v2 decoder counts it
-- | (`Format.Analysis.Modifier.deepestNesting`), and not by the parse's
-- | edges. A subject's, an object's and a verb's modifiers stand at
-- | level 0. An adverb's, an adjective's and a phrase's adverbs, a
-- | phrase's object's modifiers, a possessive's modifiers, and a noun
-- | phrase's appositive with its modifiers stand one level below what
-- | they belong to. A modifier below `deepestLevel` is refused unread at
-- | its word, as the decoder refuses it at its path, and left to read
-- | later in its part (P2-T06 review F9); so the mapping never recurses
-- | more than a bounded number of times, however deep the parse.
module Features.FromDependencies.Levels
  ( deepestLevel
  , isBeyond
  , beyond
  ) where

import Prelude

import Features.FromDependencies.Mapped (Mapped, refusedPending)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )
import Features.FromDependencies.Role (Role)

-- | The deepest level a modifier may stand at, JSON v2's.
deepestLevel ∷ Int
deepestLevel = 32

-- | Whether a modifier at the level lies below the deepest.
isBeyond ∷ Int → Boolean
isBeyond level = level > deepestLevel

-- | The node, a modifier below the deepest level, refused unread and
-- | left to read later in the part given.
beyond ∷ ∀ a. Role → Node → Mapped a
beyond role node = refusedPending (tooDeep node) [ { role, node } ]

tooDeep ∷ Node → Refusal
tooDeep node =
  { kind: TooDeep
  , culprit: WordAt node.id
  , says: show node.label <> " is a modifier nested more than "
      <> show deepestLevel
      <> " levels deep, deeper than an analysis nests"
  }
