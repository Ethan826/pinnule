-- | Rule 5 of readable-functional-code: a number other than 0, 1 and 2
-- | belongs in a named top-level constant, either as its whole value or as
-- | a field of a settings record. A literal anywhere else is a finding,
-- | including in a pattern, an instance, a constant's own where bindings
-- | and a point-free function. Negating a literal does not exempt it.
module Style.Rule.Number (numberFindings) where

import Prelude

import Data.Array as Array
import PureScript.CST.Traversal
  ( defaultMonoidalVisitor
  , foldMapDecl
  , foldMapExpr
  )
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Syntax (isConstant)

ruleId ∷ String
ruleId = "number"

message ∷ String
message = "name this number in a top-level constant"

exemptIntegers ∷ Array Int
exemptIntegers = [ 0, 1, 2 ]

exemptNumbers ∷ Array Number
exemptNumbers = [ 0.0, 1.0, 2.0 ]

-- | Findings for one declaration of a module.
numberFindings
  ∷ Array (CST.Declaration Void) → CST.Declaration Void → Array Finding
numberFindings declarations declaration = map toFinding
  (Array.filter outsideConstant (literalsIn declaration))
  where
  allowed = constantBodyLiterals declarations declaration
  outsideConstant range = not (Array.elem range.start allowed)
  toFinding range = findingAt ruleId message range

-- | Where the literals in a constant's own value start.
constantBodyLiterals
  ∷ Array (CST.Declaration Void) → CST.Declaration Void → Array CST.SourcePos
constantBodyLiterals declarations declaration = case declaration of
  CST.DeclValue fields → valueLiterals declarations fields
  _ → []

valueLiterals
  ∷ Array (CST.Declaration Void)
  → CST.ValueBindingFields Void
  → Array CST.SourcePos
valueLiterals declarations fields
  | isConstant declarations fields = bodyStarts fields.guarded
  | otherwise = []

bodyStarts ∷ CST.Guarded Void → Array CST.SourcePos
bodyStarts guarded = case guarded of
  CST.Unconditional _ (CST.Where body) → startsIn body.expr
  _ → []

startsIn ∷ CST.Expr Void → Array CST.SourcePos
startsIn body = map _.start (foldMapExpr visitor body)
  where
  visitor = defaultMonoidalVisitor
    { onExpr = expressionLiterals, onBinder = binderLiterals }

literalsIn ∷ CST.Declaration Void → Array CST.SourceRange
literalsIn declaration = foldMapDecl visitor declaration
  where
  visitor = defaultMonoidalVisitor
    { onExpr = expressionLiterals, onBinder = binderLiterals }

expressionLiterals ∷ CST.Expr Void → Array CST.SourceRange
expressionLiterals expression = case expression of
  CST.ExprInt token value → unnamedInteger token value
  CST.ExprNumber token value → unnamedNumber token value
  _ → []

binderLiterals ∷ CST.Binder Void → Array CST.SourceRange
binderLiterals binder = case binder of
  CST.BinderInt _ token value → unnamedInteger token value
  CST.BinderNumber _ token value → unnamedNumber token value
  _ → []

unnamedInteger ∷ CST.SourceToken → CST.IntValue → Array CST.SourceRange
unnamedInteger token value = case value of
  CST.SmallInt amount → unlessExempt (Array.elem amount exemptIntegers) token
  _ → [ token.range ]

unnamedNumber ∷ CST.SourceToken → Number → Array CST.SourceRange
unnamedNumber token value =
  unlessExempt (Array.elem value exemptNumbers) token

unlessExempt ∷ Boolean → CST.SourceToken → Array CST.SourceRange
unlessExempt exempt token = if exempt then [] else [ token.range ]
