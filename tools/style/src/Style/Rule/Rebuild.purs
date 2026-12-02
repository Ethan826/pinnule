-- | Rule 4 of readable-functional-code, for an `Either` rebuilt (owner
-- | ruling R1, 2026-12-02): an `either` whose first function is `Left`,
-- | `Left` composed after a function, or a lambda that only applies
-- | `Left`, rebuilds the `Left` and returns an `Either`, so it is
-- | `lmap f x`, `map g x`, `bimap f g x`, or, when its second function
-- | returns an `Either` of its own, `lmap f x >>= g`. A two-arm case on
-- | `Left` and `Right` whose `Left` arm only applies `Left`, by
-- | juxtaposition or `$`, in parentheses or not, is the same, whatever
-- | its `Right` arm does, guards included.
-- | An `either` whose first function is any other name, a `Left` arm
-- | that does other work or has a where, a nested pattern, or a third
-- | arm keeps its form.
module Style.Rule.Rebuild (rebuildFindings) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), isNothing, maybe)
import Data.Tuple (Tuple(..), fst)
import PureScript.CST.Range (rangeOf)
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Syntax (properText, qualifiedText, termOf)

-- | A case arm: its patterns and its right-hand side.
type Arm = Tuple (CST.Separated (CST.Binder Void)) (CST.Guarded Void)

-- | An operator and the operand after it.
type Operation = Tuple (CST.QualifiedName CST.Operator) (CST.Expr Void)

ruleId ∷ String
ruleId = "eliminator"

message ∷ String
message = "this rebuilds an Either: use lmap, map, bimap or >>="

-- | The finding for an `either` or a case that rebuilds an `Either`.
rebuildFindings ∷ CST.Expr Void → Array Finding
rebuildFindings expression =
  if rebuilds expression then [ finding ] else []
  where
  finding = findingAt ruleId message (rangeOf expression)

rebuilds ∷ CST.Expr Void → Boolean
rebuilds expression = case expression of
  CST.ExprApp head arguments → eitherRebuilding head arguments
  CST.ExprCase caseOf → caseRebuilding caseOf
  _ → false

-- | `either` applied first to a function that builds a `Left`.
eitherRebuilding
  ∷ CST.Expr Void → NonEmptyArray (CST.AppSpine CST.Expr Void) → Boolean
eitherRebuilding head arguments = namedEither head
  && maybe false buildsLeft (Array.head terms)
  && Array.length terms >= 2
  where
  terms = Array.mapMaybe termOf (NonEmptyArray.toArray arguments)

namedEither ∷ CST.Expr Void → Boolean
namedEither expression = case expression of
  CST.ExprIdent name → isNamed "either" name
  _ → false

isNamed ∷ String → CST.QualifiedName CST.Ident → Boolean
isNamed text name = qualifiedText name == text

-- | `Left`, `Left <<< f`, `f >>> Left`, or a lambda of one plain binder
-- | that only applies `Left`, in parentheses or not (review round 2,
-- | F5).
buildsLeft ∷ CST.Expr Void → Boolean
buildsLeft expression = case expression of
  CST.ExprParens (CST.Wrapped wrapped) → buildsLeft wrapped.value
  CST.ExprOp first operations → composedLeft first operations
  CST.ExprLambda lambda → lambdaLeft lambda
  _ → isLeft expression

-- | `\x → Left y`, its body as a `Left` arm's is.
lambdaLeft ∷ CST.Lambda Void → Boolean
lambdaLeft lambda = NonEmptyArray.length lambda.binders == 1
  && simpleBinder (NonEmptyArray.head lambda.binders)
  && appliesLeft lambda.body

composedLeft ∷ CST.Expr Void → NonEmptyArray Operation → Boolean
composedLeft first operations = leftFirst || leftLast
  where
  Tuple firstOperator _ = NonEmptyArray.head operations
  Tuple lastOperator lastOperand = NonEmptyArray.last operations
  leftFirst = isLeft first && operatorText firstOperator == "<<<"
  leftLast = isLeft lastOperand && operatorText lastOperator == ">>>"

isLeft ∷ CST.Expr Void → Boolean
isLeft expression = case expression of
  CST.ExprConstructor name → isProper "Left" name
  _ → false

isProper ∷ String → CST.QualifiedName CST.Proper → Boolean
isProper text name = properText name == text

operatorText ∷ CST.QualifiedName CST.Operator → String
operatorText (CST.QualifiedName { name: CST.Operator text }) = text

-- | Two arms on one value, a `Left` arm that only applies `Left` and a
-- | `Right` arm.
caseRebuilding ∷ CST.CaseOf Void → Boolean
caseRebuilding caseOf = singleHead && pairRebuilding arms
  where
  CST.Separated heads = caseOf.head
  singleHead = Array.null heads.tail
  arms = NonEmptyArray.toArray caseOf.branches

pairRebuilding ∷ Array Arm → Boolean
pairRebuilding arms = case arms of
  [ first, second ] → inEitherOrder first second
  _ → false

inEitherOrder ∷ Arm → Arm → Boolean
inEitherOrder first second = leftThenRight first second
  || leftThenRight second first

leftThenRight ∷ Arm → Arm → Boolean
leftThenRight leftArm rightArm = rebuildingLeft leftArm && onRight rightArm

-- | `Left v → Left x`, unguarded, with no where.
rebuildingLeft ∷ Arm → Boolean
rebuildingLeft (Tuple binders guarded) = constructorBinder "Left" binders
  && maybe false appliesLeft (plainBody guarded)

-- | `Right v` or `Right _`, with any right-hand side.
onRight ∷ Arm → Boolean
onRight (Tuple binders _) = constructorBinder "Right" binders

-- | One pattern: the constructor named, binding a name or nothing.
constructorBinder ∷ String → CST.Separated (CST.Binder Void) → Boolean
constructorBinder name (CST.Separated binders) = Array.null binders.tail
  && namedBinder name binders.head

namedBinder ∷ String → CST.Binder Void → Boolean
namedBinder name binder = case binder of
  CST.BinderConstructor constructor [ inner ] →
    carries name constructor inner
  _ → false

carries ∷ String → CST.QualifiedName CST.Proper → CST.Binder Void → Boolean
carries name constructor inner = isProper name constructor
  && simpleBinder inner

simpleBinder ∷ CST.Binder Void → Boolean
simpleBinder binder = case binder of
  CST.BinderVar _ → true
  CST.BinderWildcard _ → true
  _ → false

plainBody ∷ CST.Guarded Void → Maybe (CST.Expr Void)
plainBody guarded = case guarded of
  CST.Unconditional _ found → withoutWhere found
  _ → Nothing

withoutWhere ∷ CST.Where Void → Maybe (CST.Expr Void)
withoutWhere (CST.Where body)
  | isNothing body.bindings = Just body.expr
  | otherwise = Nothing

-- | `Left` applied to one argument, by juxtaposition or by `$`, in
-- | parentheses or not.
appliesLeft ∷ CST.Expr Void → Boolean
appliesLeft expression = case expression of
  CST.ExprParens (CST.Wrapped wrapped) → appliesLeft wrapped.value
  CST.ExprApp head arguments → leftOnOne head arguments
  CST.ExprOp first operations → leftApplied first operations
  _ → false

-- | `Left $ x`: `Left`, then one `$`.
leftApplied ∷ CST.Expr Void → NonEmptyArray Operation → Boolean
leftApplied first operations = isLeft first
  && NonEmptyArray.length operations == 1
  && operatorText (fst (NonEmptyArray.head operations)) == "$"

leftOnOne
  ∷ CST.Expr Void → NonEmptyArray (CST.AppSpine CST.Expr Void) → Boolean
leftOnOne head arguments = isLeft head && NonEmptyArray.length arguments == 1
