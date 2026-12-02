-- | Rule 4 of readable-functional-code: a two-arm match on Maybe or
-- | Either whose arms only hand the value on is `maybe`, `either` or
-- | `fromMaybe`. A computed fallback, an arm that does work, a nested
-- | pattern, a third arm, a guard or a where keeps the case. A case whose
-- | `Left` arm only applies `Left` is `Style.Rule.Rebuild`'s to report.
module Style.Rule.Eliminator (eliminatorFindings) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), fromMaybe, isNothing, maybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import PureScript.CST.Range (rangeOf)
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Syntax (atomic, identText, properText, qualifiedText, termOf)

-- | What an arm's pattern binds: a constructor with one variable, the
-- | empty constructor, a wildcard, or anything else.
data Shape = Carrying String String | Empty | Wildcard | Other

-- | An arm reduced to its one pattern and its body.
type Arm = Tuple (CST.Binder Void) (CST.Expr Void)

ruleId ∷ String
ruleId = "eliminator"

message ∷ String
message = "use maybe, either or fromMaybe instead of this two-arm case"

-- | The finding for a replaceable case, if this expression is one.
eliminatorFindings ∷ CST.Expr Void → Array Finding
eliminatorFindings expression = case expression of
  CST.ExprCase caseOf → caseFindings caseOf
  _ → []

caseFindings ∷ CST.CaseOf Void → Array Finding
caseFindings caseOf = if replaceable caseOf then [ finding ] else []
  where
  finding = findingAt ruleId message (rangeOf (CST.ExprCase caseOf))

replaceable ∷ CST.CaseOf Void → Boolean
replaceable caseOf = singleHead && maybe false pairReplaceable arms
  where
  singleHead = Array.null (headsOf caseOf.head)
  arms = traverse armOf (NonEmptyArray.toArray caseOf.branches)

headsOf
  ∷ CST.Separated (CST.Expr Void)
  → Array
      ( Tuple CST.SourceToken
          (CST.Expr Void)
      )
headsOf (CST.Separated separated) = separated.tail

pairReplaceable ∷ Array Arm → Boolean
pairReplaceable arms = case arms of
  [ first, second ] → inEitherOrder first second
  _ → false

inEitherOrder ∷ Arm → Arm → Boolean
inEitherOrder first second = handsOnPair first second
  || handsOnPair second first

armOf
  ∷ Tuple (CST.Separated (CST.Binder Void)) (CST.Guarded Void)
  → Maybe Arm
armOf (Tuple binders guarded) = case guarded of
  CST.Unconditional _ body → plainArm binders body
  _ → Nothing

plainArm ∷ CST.Separated (CST.Binder Void) → CST.Where Void → Maybe Arm
plainArm (CST.Separated binders) (CST.Where body)
  | Array.null binders.tail && isNothing body.bindings =
      Just (Tuple binders.head body.expr)
  | otherwise = Nothing

handsOnPair ∷ Arm → Arm → Boolean
handsOnPair (Tuple firstBinder firstBody) (Tuple secondBinder secondBody) =
  case shapeOf firstBinder, shapeOf secondBinder of
    Carrying "Just" variable, Empty → optional variable firstBody secondBody
    Carrying "Just" variable, Wildcard →
      optional variable firstBody secondBody
    Carrying "Left" left, Carrying "Right" right →
      eitherHandsOn left firstBody right secondBody
    _, _ → false

-- | Both arms hand their value on, and the `Left` arm does not rebuild
-- | the `Either`.
eitherHandsOn
  ∷ String → CST.Expr Void → String → CST.Expr Void → Boolean
eitherHandsOn left leftBody right rightBody =
  bothHandOn left leftBody right rightBody && not (buildsLeft leftBody)

-- | A `Left` arm that only applies `Left` rebuilds the `Either`, which
-- | `Style.Rule.Rebuild` reports with its own advice.
buildsLeft ∷ CST.Expr Void → Boolean
buildsLeft body = case body of
  CST.ExprApp (CST.ExprConstructor name) _ → isLeftName name
  _ → false

isLeftName ∷ CST.QualifiedName CST.Proper → Boolean
isLeftName name = properText name == "Left"

optional ∷ String → CST.Expr Void → CST.Expr Void → Boolean
optional variable body fallbackBody = handsOn variable body
  && isFallback fallbackBody

bothHandOn ∷ String → CST.Expr Void → String → CST.Expr Void → Boolean
bothHandOn left leftBody right rightBody = handsOn left leftBody
  && handsOn right rightBody

shapeOf ∷ CST.Binder Void → Shape
shapeOf binder = case binder of
  CST.BinderConstructor name [ CST.BinderVar variable ] →
    carrying name variable
  CST.BinderConstructor name [] → emptyShape name
  CST.BinderWildcard _ → Wildcard
  _ → Other

carrying ∷ CST.QualifiedName CST.Proper → CST.Name CST.Ident → Shape
carrying name variable = Carrying (properText name) (identText variable)

emptyShape ∷ CST.QualifiedName CST.Proper → Shape
emptyShape name
  | properText name == "Nothing" = Empty
  | otherwise = Other

-- | The body is the bound name, or a call whose last argument is the bound
-- | name and whose other parts are plain values that do not mention it.
handsOn ∷ String → CST.Expr Void → Boolean
handsOn variable body = case body of
  CST.ExprIdent name → isVariable variable name
  CST.ExprApp head arguments → handsOnCall variable head arguments
  _ → false

handsOnCall
  ∷ String
  → CST.Expr Void
  → NonEmptyArray.NonEmptyArray (CST.AppSpine CST.Expr Void)
  → Boolean
handsOnCall variable head arguments = lastIsVariable
  && Array.all (plainWithout variable) (Array.cons head initial)
  where
  terms = Array.mapMaybe termOf (NonEmptyArray.toArray arguments)
  lastIsVariable = maybe false (isVariableExpression variable)
    (Array.last terms)
  initial = fromMaybe [] (Array.init terms)

plainWithout ∷ String → CST.Expr Void → Boolean
plainWithout variable expression = atomic expression
  && not (mentions variable expression)

mentions ∷ String → CST.Expr Void → Boolean
mentions variable expression = case expression of
  CST.ExprIdent name → isVariable variable name
  CST.ExprRecordAccessor accessor → mentions variable accessor.expr
  CST.ExprParens (CST.Wrapped wrapped) → mentions variable wrapped.value
  CST.ExprNegate _ inner → mentions variable inner
  _ → false

isVariableExpression ∷ String → CST.Expr Void → Boolean
isVariableExpression variable expression = case expression of
  CST.ExprIdent name → isVariable variable name
  _ → false

isVariable ∷ String → CST.QualifiedName CST.Ident → Boolean
isVariable variable name = qualifiedText name == variable

-- | A plain value, or a constructor applied to plain values.
isFallback ∷ CST.Expr Void → Boolean
isFallback expression = atomic expression || constructorOnPlain expression

constructorOnPlain ∷ CST.Expr Void → Boolean
constructorOnPlain expression = case expression of
  CST.ExprApp (CST.ExprConstructor _) arguments →
    Array.all plainTerm (NonEmptyArray.toArray arguments)
  _ → false

plainTerm ∷ CST.AppSpine CST.Expr Void → Boolean
plainTerm spine = case spine of
  CST.AppTerm term → atomic term
  _ → true
