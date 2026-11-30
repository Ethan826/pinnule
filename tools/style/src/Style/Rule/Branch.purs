-- | Rule 3 of readable-functional-code: a case arm, a guard or an if
-- | branch holds a name, a literal or a field of a name; or a call, a
-- | constructor, a record, an array, a record update or an operator on
-- | those, with at most one call on names nested inside. An operator
-- | applied to a call, a lambda, a nested if or case, and a let are
-- | logic. A do block is allowed in a branch only in a test module.
module Style.Rule.Branch (branchFindings) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (sum)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple, snd)
import PureScript.CST.Range (rangeOf)
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Syntax (atomic, branchBodies, separatedItems, termOf)

ruleId ∷ String
ruleId = "branch-shape"

message ∷ String
message = "move the logic in this branch into a named function"

-- | Findings for one declaration; the flag marks a test module.
branchFindings ∷ Boolean → CST.Declaration Void → Array Finding
branchFindings testModule declaration = map toFinding
  (Array.filter disallowed (branchBodies declaration))
  where
  disallowed body = not (allowed testModule body)
  toFinding body = findingAt ruleId message (rangeOf body)

allowed ∷ Boolean → CST.Expr Void → Boolean
allowed testModule body = maybe false withinOne (shapeOf testModule body)
  where
  withinOne calls = calls <= 1

-- | How many calls a branch body nests, when its form is allowed.
shapeOf ∷ Boolean → CST.Expr Void → Maybe Int
shapeOf testModule wrappedBody = case body of
  CST.ExprApp head arguments → callShape head arguments
  CST.ExprRecord (CST.Wrapped wrapped) → partsShape (recordParts wrapped)
  CST.ExprArray (CST.Wrapped wrapped) → partsShape (arrayParts wrapped)
  CST.ExprRecordUpdate base updates → updateShape base updates
  CST.ExprOp first operations → operatorShape first operations
  CST.ExprDo _ → doShape testModule
  _ → atomShape body
  where
  body = unwrapped wrappedBody

-- | An expression without the parentheses and type annotations around it.
unwrapped ∷ CST.Expr Void → CST.Expr Void
unwrapped expression = case expression of
  CST.ExprParens (CST.Wrapped wrapped) → unwrapped wrapped.value
  CST.ExprTyped inner _ _ → unwrapped inner
  _ → expression

doShape ∷ Boolean → Maybe Int
doShape testModule = if testModule then Just 0 else Nothing

atomShape ∷ CST.Expr Void → Maybe Int
atomShape body = if atomic body then Just 0 else Nothing

callShape
  ∷ CST.Expr Void
  → NonEmptyArray.NonEmptyArray (CST.AppSpine CST.Expr Void)
  → Maybe Int
callShape head arguments =
  if atomic head then partsShape terms else Nothing
  where
  terms = Array.mapMaybe termOf (NonEmptyArray.toArray arguments)

partsShape ∷ Array (CST.Expr Void) → Maybe Int
partsShape parts = map sum (traverse partShape parts)

-- | An atom nests no call; a call on atoms nests one.
partShape ∷ CST.Expr Void → Maybe Int
partShape part
  | atomic part = Just 0
  | simpleCall part = Just 1
  | otherwise = Nothing

simpleCall ∷ CST.Expr Void → Boolean
simpleCall part = case part of
  CST.ExprParens (CST.Wrapped wrapped) → simpleCall wrapped.value
  CST.ExprApp head arguments → callOnAtoms head arguments
  _ → false

callOnAtoms
  ∷ CST.Expr Void
  → NonEmptyArray.NonEmptyArray (CST.AppSpine CST.Expr Void)
  → Boolean
callOnAtoms head arguments = atomic head && Array.all atomic terms
  where
  terms = Array.mapMaybe termOf (NonEmptyArray.toArray arguments)

recordParts
  ∷ { value ∷ Maybe (CST.Separated (CST.RecordLabeled (CST.Expr Void)))
    , open ∷ CST.SourceToken
    , close ∷ CST.SourceToken
    }
  → Array (CST.Expr Void)
recordParts wrapped = maybe [] fieldValues wrapped.value
  where
  fieldValues separated = Array.mapMaybe fieldValue
    (separatedItems separated)

fieldValue ∷ CST.RecordLabeled (CST.Expr Void) → Maybe (CST.Expr Void)
fieldValue field = case field of
  CST.RecordField _ _ value → Just value
  CST.RecordPun _ → Nothing

arrayParts
  ∷ { value ∷ Maybe (CST.Separated (CST.Expr Void))
    , open ∷ CST.SourceToken
    , close ∷ CST.SourceToken
    }
  → Array (CST.Expr Void)
arrayParts wrapped = maybe [] separatedItems wrapped.value

updateShape
  ∷ CST.Expr Void
  → CST.DelimitedNonEmpty (CST.RecordUpdate Void)
  → Maybe Int
updateShape base (CST.Wrapped wrapped) =
  if atomic base then bind leaves partsShape else Nothing
  where
  leaves = traverse leafValue (separatedItems wrapped.value)

leafValue ∷ CST.RecordUpdate Void → Maybe (CST.Expr Void)
leafValue update = case update of
  CST.RecordUpdateLeaf _ _ value → Just value
  CST.RecordUpdateBranch _ _ → Nothing

operatorShape
  ∷ CST.Expr Void
  → NonEmptyArray.NonEmptyArray
      (Tuple (CST.QualifiedName CST.Operator) (CST.Expr Void))
  → Maybe Int
operatorShape first operations =
  if Array.all atomic operands then Just 0 else Nothing
  where
  operands = Array.cons first (map snd (NonEmptyArray.toArray operations))
