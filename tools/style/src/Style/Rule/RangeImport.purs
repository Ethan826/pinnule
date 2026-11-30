-- | The import side of rule 11 of readable-functional-code: whether a
-- | module's imports bring `range` into scope, and the finding for a module
-- | that re-exports `range` or `..`. Also the names the rule looks for.
module Style.Rule.RangeImport
  ( rangeImported
  , rangeName
  , rangeOperator
  , reexportFindings
  , ruleId
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldMap)
import Data.Maybe (Maybe, isNothing, maybe)
import Data.Tuple (Tuple(..))
import PureScript.CST.Range (rangeOf)
import PureScript.CST.Types as CST
import Style.Finding (Finding, findingAt)
import Style.Syntax (delimitedItems, identText, separatedItems)

ruleId ∷ String
ruleId = "range"

rangeName ∷ String
rangeName = "range"

rangeOperator ∷ String
rangeOperator = ".."

exportMessage ∷ String
exportMessage = "do not re-export range"

-- | Modules whose open import brings `range` into scope.
rangeModules ∷ Array String
rangeModules =
  [ "Data.Array", "Data.Array.NonEmpty", "Data.List", "Data.List.Lazy" ]

-- | Whether the module's unqualified imports bring `range` into scope.
rangeImported ∷ CST.ModuleHeader Void → Boolean
rangeImported (CST.ModuleHeader header) =
  Array.any bringsRangeUnqualified header.imports

-- | Findings for a module header that re-exports a module importing
-- | `range` or `..`.
reexportFindings ∷ CST.ModuleHeader Void → Array Finding
reexportFindings (CST.ModuleHeader header) = foldMap exportFindings exports
  where
  exports = maybe [] delimitedItems header.exports
  exportFindings export = reexported header.imports export

bringsRangeUnqualified ∷ CST.ImportDecl Void → Boolean
bringsRangeUnqualified (CST.ImportDecl declaration) =
  isNothing declaration.qualified
    && maybe openRangeModule bringsRange declaration.names
  where
  openRangeModule = Array.elem (moduleText declaration.module) rangeModules

reexported ∷ Array (CST.ImportDecl Void) → CST.Export Void → Array Finding
reexported imports export = case export of
  CST.ExportModule _ name → reexportOf imports name
  _ → []

reexportOf
  ∷ Array (CST.ImportDecl Void)
  → CST.Name CST.ModuleName
  → Array Finding
reexportOf imports name
  | Array.any (importsRange name) imports = [ exportFinding name ]
  | otherwise = []

exportFinding ∷ CST.Name CST.ModuleName → Finding
exportFinding name = findingAt ruleId exportMessage (rangeOf name)

importsRange ∷ CST.Name CST.ModuleName → CST.ImportDecl Void → Boolean
importsRange exported (CST.ImportDecl declaration) =
  moduleText exported == visibleName && maybe true bringsRange
    declaration.names
  where
  visibleName = maybe (moduleText declaration.module) aliasText
    declaration.qualified
  aliasText (Tuple _ alias) = moduleText alias

bringsRange
  ∷ Tuple (Maybe CST.SourceToken) (CST.DelimitedNonEmpty (CST.Import Void))
  → Boolean
bringsRange (Tuple hiding (CST.Wrapped wrapped)) = listed == isNothing hiding
  where
  listed = Array.any isRangeImport (separatedItems wrapped.value)

isRangeImport ∷ CST.Import Void → Boolean
isRangeImport item = case item of
  CST.ImportValue name → isRangeIdent name
  CST.ImportOp name → isRangeOperatorName name
  _ → false

isRangeIdent ∷ CST.Name CST.Ident → Boolean
isRangeIdent name = identText name == rangeName

isRangeOperatorName ∷ CST.Name CST.Operator → Boolean
isRangeOperatorName name = operatorText name == rangeOperator

operatorText ∷ CST.Name CST.Operator → String
operatorText (CST.Name { name: CST.Operator text }) = text

moduleText ∷ CST.Name CST.ModuleName → String
moduleText (CST.Name { name: CST.ModuleName text }) = text
