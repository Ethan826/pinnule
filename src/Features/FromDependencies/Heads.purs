-- | The head of a noun phrase or a possessive (P2-T06 ruling 3): a `PRON`
-- | is a pronoun; a `PROPN` with its `flat` and `flat:name` children, of
-- | any part of speech ("James I"), and its `compound` and `nmod:desc`
-- | children that are `PROPN` ("Charter Oak", "Mr. Smith") is one name,
-- | its words in sentence order; anything else, a `PROPN` alone among
-- | them, is a noun. A name's words take no children of their own.
module Features.FromDependencies.Heads
  ( Headed
  , headedBy
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Data.Traversable (traverse, traverse_)
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Word (mkNameWord)
import Features.FromDependencies.Mapped (Mapped, refused)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Refusal (RefusalKind(..))
import Features.FromDependencies.Relations
  ( nameParts
  , pronoun
  , properNoun
  , titleParts
  )
import Features.FromDependencies.Rules (childless, refusalAt, relationIn)
import Features.FromDependencies.Tree (Tree)

-- | The head, and the node's children that are not part of it.
type Headed = { head ∷ Mapped Head, rest ∷ Array Node }

-- | The node's head, from the children given.
headedBy ∷ Tree → Node → Array Node → Headed
headedBy tree node children =
  { head: headWith tree node sorted.yes, rest: sorted.no }
  where
  sorted = Array.partition (isNamePart node) children

-- | Whether the child is a word of the node's name.
isNamePart ∷ Node → Node → Boolean
isNamePart node child = node.upos == properNoun
  && (relationIn nameParts child || title)
  where
  title = relationIn titleParts child && child.upos == properNoun

headWith ∷ Tree → Node → Array Node → Mapped Head
headWith tree node members
  | not (Array.null members) = nameOf tree node members
  | node.upos == pronoun = pure (Pronoun node.label)
  | otherwise = pure (Noun node.label)

-- | The name of the node and its members, in sentence order.
nameOf ∷ Tree → Node → Array Node → Mapped Head
nameOf tree node members = ado
  _ ← traverse_ (childless tree) members
  head ← maybe unwritable (pure <<< Name) (NonEmptyArray.fromArray =<< words)
  in head
  where
  ordered = Array.sortWith _.id ([ node ] <> members)
  words = traverse (mkNameWord <<< _.label) ordered
  unwritable = refused (refusalAt TextMismatch node notOneWord)
  notOneWord = show node.label <> "'s name holds a word with a space in it"
