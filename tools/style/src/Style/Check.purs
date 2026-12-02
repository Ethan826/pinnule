-- | The style checker: parses one PureScript module and reports every
-- | readable-functional-code rule it breaks that a syntax tree can decide
-- | (rules 1, 3, 4, 5, 6, 8, 9 and 11; rule 7 is scripts/layout.mjs).
-- | Test modules are exempt from rules 5, 6 and 8 and may hold a do block
-- | in a branch. A module that does not parse cleanly is one finding: a
-- | tree the parser recovered is never checked.
module Style.Check (check) where

import Prelude

import Data.Foldable (foldMap)
import PureScript.CST (RecoveredParserResult(..), parseModule)
import PureScript.CST.Traversal (defaultMonoidalVisitor, foldMapModule)
import PureScript.CST.Types as CST
import Style.Finding (Finding)
import Style.Rule.Branch (branchFindings)
import Style.Rule.Budget (budgetFindings)
import Style.Rule.Eliminator (eliminatorFindings)
import Style.Rule.Name (nameFindings)
import Style.Rule.Number (numberFindings)
import Style.Rule.Order (orderFindings)
import Style.Rule.Range (rangeFindings)
import Style.Rule.RangeImport (rangeImported, reexportFindings)
import Style.Rule.Rebuild (rebuildFindings)
import Style.Syntax (constantNames)

-- | The one finding for a module that does not parse cleanly.
parseFinding ∷ Finding
parseFinding =
  { rule: "parse", line: 1, message: "the module does not parse cleanly" }

-- | Every finding in a module's source; the flag marks a test module.
check ∷ Boolean → String → Array Finding
check testModule source = case parseModule source of
  ParseSucceeded parsed → moduleFindings testModule parsed
  ParseSucceededWithErrors _ _ → [ parseFinding ]
  ParseFailed _ → [ parseFinding ]

moduleFindings ∷ Boolean → CST.Module Void → Array Finding
moduleFindings testModule parsed = foldMapModule visitor parsed
  <> foldMap everyModule declarations
  <> reexportFindings header
  <> foldMap (productionOnly testModule) [ orderFindings parsed ]
  <> foldMap (productionOnly testModule) (map production declarations)
  where
  CST.Module parts = parsed
  header = parts.header
  CST.ModuleBody body = parts.body
  declarations = body.decls
  scope =
    { constants: constantNames declarations
    , imported: rangeImported header
    }
  visitor = defaultMonoidalVisitor { onExpr = expressionFindings }
  everyModule declaration = branchFindings testModule declaration
    <> nameFindings declarations declaration
    <> rangeFindings scope declaration
  production declaration = numberFindings declarations declaration
    <> budgetFindings declaration

productionOnly ∷ Boolean → Array Finding → Array Finding
productionOnly testModule findings = if testModule then [] else findings

expressionFindings ∷ CST.Expr Void → Array Finding
expressionFindings expression = letFindings expression
  <> eliminatorFindings expression
  <> rebuildFindings expression

letFindings ∷ CST.Expr Void → Array Finding
letFindings expression = case expression of
  CST.ExprLet letIn → [ letFinding letIn.keyword ]
  _ → []

letFinding ∷ CST.SourceToken → Finding
letFinding keyword =
  { rule: "let-in"
  , line: keyword.range.start.line + 1
  , message: "use where instead of let … in"
  }
