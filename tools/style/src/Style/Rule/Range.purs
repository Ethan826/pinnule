-- | Rule 11 of readable-functional-code: `range` and `..` need both bounds
-- | written at the call, each a literal, a top-level constant of this
-- | module, or arithmetic on those. A partly applied or unapplied range is
-- | a finding, and so is a module that re-exports `range` or `..`.
module Style.Rule.Range (rangeFindings) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (isJust, isNothing)
import Data.Tuple (Tuple, fst, snd)
import PureScript.CST.Range (rangeOf)
import PureScript.CST.Traversal (defaultMonoidalVisitor, foldMapDecl)
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Rule.RangeImport (rangeName, rangeOperator, ruleId)
import Style.Syntax (termOf)

-- | A call of `range` or a use of `..`: where it is, where its head is,
-- | how many bounds it has and whether every bound is written out.
type Call =
  { whole ∷ CST.SourceRange
  , head ∷ CST.SourceRange
  , arity ∷ Int
  , boundsWritten ∷ Boolean
  }

-- | What a name refers to, as far as this rule is concerned.
type Scope = { constants ∷ Array String, imported ∷ Boolean }

boundsMessage ∷ String
boundsMessage = "write both bounds of the range as literals or constants"

arithmetic ∷ Array String
arithmetic = [ "+", "-", "*", "/" ]

-- | Findings in one declaration, given the module's constant names and
-- | whether an unqualified `range` is the imported one. A qualified
-- | `range` always is; a local name `range` is not.
rangeFindings ∷ Scope → CST.Declaration Void → Array Finding
rangeFindings scope declaration = map boundsFinding
  (map _.whole (Array.filter isBad calls) <> Array.filter unapplied uses)
  where
  calls = foldMapDecl callVisitor declaration
  uses = foldMapDecl useVisitor declaration
  callVisitor = defaultMonoidalVisitor { onExpr = rangeCalls scope }
  useVisitor = defaultMonoidalVisitor { onExpr = rangeUses scope.imported }
  heads = map _.head calls
  isBad call = call.arity /= 2 || not call.boundsWritten
  unapplied use = not (Array.elem use heads)

boundsFinding ∷ CST.SourceRange → Finding
boundsFinding range = findingAt ruleId boundsMessage range

rangeCalls ∷ Scope → CST.Expr Void → Array Call
rangeCalls scope expression = case expression of
  CST.ExprApp (CST.ExprIdent name) arguments →
    applicationCall scope expression name arguments
  CST.ExprOp first operations →
    operatorCall scope.constants expression first operations
  CST.ExprOpName name → sectionCall expression name
  _ → []

applicationCall
  ∷ Scope
  → CST.Expr Void
  → CST.QualifiedName CST.Ident
  → NonEmptyArray.NonEmptyArray (CST.AppSpine CST.Expr Void)
  → Array Call
applicationCall scope whole name arguments =
  if refersToRange scope.imported name then [ call ] else []
  where
  terms = Array.mapMaybe termOf (NonEmptyArray.toArray arguments)
  call = callOf scope.constants whole (rangeOf name) terms

-- | Whether a name is the library's `range`: qualified, or unqualified
-- | while the module imports it.
refersToRange ∷ Boolean → CST.QualifiedName CST.Ident → Boolean
refersToRange imported (CST.QualifiedName name) =
  identOf name.name == rangeName && (imported || isJust name.module)
  where
  identOf (CST.Ident text) = text

operatorCall
  ∷ Array String
  → CST.Expr Void
  → CST.Expr Void
  → NonEmptyArray.NonEmptyArray
      (Tuple (CST.QualifiedName CST.Operator) (CST.Expr Void))
  → Array Call
operatorCall constants whole first operations =
  if Array.any isRangeOperator operators then [ call ] else []
  where
  pairs = NonEmptyArray.toArray operations
  operators = map fst pairs
  operands = Array.cons first (map snd pairs)
  call = (callOf constants whole (rangeOf whole) operands) { arity = 2 }

sectionCall ∷ CST.Expr Void → CST.QualifiedName CST.Operator → Array Call
sectionCall whole name =
  if isRangeOperator name then [ section ] else []
  where
  here = rangeOf whole
  section = { whole: here, head: here, arity: 0, boundsWritten: false }

callOf
  ∷ Array String
  → CST.Expr Void
  → CST.SourceRange
  → Array (CST.Expr Void)
  → Call
callOf constants whole head terms =
  { whole: rangeOf whole
  , head
  , arity: Array.length terms
  , boundsWritten: Array.all (writtenBound constants) terms
  }

rangeUses ∷ Boolean → CST.Expr Void → Array CST.SourceRange
rangeUses imported expression = case expression of
  CST.ExprIdent name → useOf imported name
  _ → []

useOf ∷ Boolean → CST.QualifiedName CST.Ident → Array CST.SourceRange
useOf imported name =
  if refersToRange imported name then [ here ] else []
  where
  here = rangeOf name

writtenBound ∷ Array String → CST.Expr Void → Boolean
writtenBound constants expression = case expression of
  CST.ExprInt _ _ → true
  CST.ExprNumber _ _ → true
  CST.ExprIdent name → isLocalConstant constants name
  CST.ExprParens (CST.Wrapped wrapped) → writtenBound constants wrapped.value
  CST.ExprNegate _ inner → writtenBound constants inner
  CST.ExprOp first operations → arithmeticOn constants first operations
  _ → false

arithmeticOn
  ∷ Array String
  → CST.Expr Void
  → NonEmptyArray.NonEmptyArray
      (Tuple (CST.QualifiedName CST.Operator) (CST.Expr Void))
  → Boolean
arithmeticOn constants first operations =
  Array.all isArithmetic (map fst pairs)
    && Array.all (writtenBound constants) (Array.cons first (map snd pairs))
  where
  pairs = NonEmptyArray.toArray operations

isLocalConstant ∷ Array String → CST.QualifiedName CST.Ident → Boolean
isLocalConstant constants (CST.QualifiedName name) =
  isNothing name.module && Array.elem (identOf name.name) constants
  where
  identOf (CST.Ident text) = text

isArithmetic ∷ CST.QualifiedName CST.Operator → Boolean
isArithmetic name = Array.elem (qualifiedOperator name) arithmetic

isRangeOperator ∷ CST.QualifiedName CST.Operator → Boolean
isRangeOperator name = qualifiedOperator name == rangeOperator

qualifiedOperator ∷ CST.QualifiedName CST.Operator → String
qualifiedOperator (CST.QualifiedName { name: CST.Operator text }) = text
