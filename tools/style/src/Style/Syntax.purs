-- | Questions about the syntax tree that several rules ask.
module Style.Syntax
  ( Site
  , atomic
  , branchBodies
  , delimitedItems
  , constantNames
  , identText
  , isConstant
  , isNamed
  , properText
  , qualifiedText
  , separatedItems
  , sitesIn
  , termOf
  , wheresOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldMap)
import Data.Maybe (Maybe(..), isNothing, maybe)
import Data.Tuple (Tuple(..), snd)
import PureScript.CST.Traversal (defaultMonoidalVisitor, foldMapDecl)
import PureScript.CST.Types as CST

-- | A guarded right-hand side, and whether it is a case arm. Arms are
-- | branches whatever their form; any other right-hand side is a branch
-- | only through its guards.
type Site = { guarded ∷ CST.Guarded Void, arm ∷ Boolean }

-- | The text of an unqualified name.
identText ∷ CST.Name CST.Ident → String
identText (CST.Name { name: CST.Ident text }) = text

-- | The text of a possibly qualified name, without its qualifier.
qualifiedText ∷ CST.QualifiedName CST.Ident → String
qualifiedText (CST.QualifiedName { name: CST.Ident text }) = text

-- | The text of a possibly qualified proper name.
properText ∷ CST.QualifiedName CST.Proper → String
properText (CST.QualifiedName { name: CST.Proper text }) = text

-- | Whether an expression is a bare name.
isNamed ∷ CST.Expr Void → Boolean
isNamed expression = case expression of
  CST.ExprIdent _ → true
  _ → false

-- | A name, a literal, an empty array or record, a field of a name, or
-- | one of those in parentheses or negated (readable-functional-code,
-- | rule 3). Branches whose bodies are atomic form a lookup table.
atomic ∷ CST.Expr Void → Boolean
atomic expression = case expression of
  CST.ExprIdent _ → true
  CST.ExprConstructor _ → true
  CST.ExprBoolean _ _ → true
  CST.ExprChar _ _ → true
  CST.ExprString _ _ → true
  CST.ExprInt _ _ → true
  CST.ExprNumber _ _ → true
  CST.ExprHole _ → true
  CST.ExprOpName _ → true
  CST.ExprArray (CST.Wrapped wrapped) → isNothing wrapped.value
  CST.ExprRecord (CST.Wrapped wrapped) → isNothing wrapped.value
  CST.ExprRecordAccessor accessor → isNamed accessor.expr
  CST.ExprParens (CST.Wrapped wrapped) → atomic wrapped.value
  CST.ExprNegate _ inner → atomic inner
  _ → false

-- | Whether a value declaration is a constant: no arguments, and a
-- | signature that is not a function type (rule 8 tells them apart by
-- | the signature). A point-free function is still a function. A local
-- | type synonym for a function type counts as a function type; one
-- | imported from another module does not (blind spot).
isConstant
  ∷ Array (CST.Declaration Void) → CST.ValueBindingFields Void → Boolean
isConstant declarations fields =
  Array.null fields.binders && not (maybe false functional signature)
  where
  functional = isFunctionType (functionSynonyms declarations)
  signature = Array.findMap signatureNamed declarations
  signatureNamed declaration = case declaration of
    CST.DeclSignature labeled → signatureFor labeled
    _ → Nothing
  signatureFor (CST.Labeled labeled)
    | identText labeled.label == identText fields.name = Just labeled.value
    | otherwise = Nothing

-- | The names of a module's top-level constants.
constantNames ∷ Array (CST.Declaration Void) → Array String
constantNames declarations = Array.nub
  (Array.mapMaybe constantName declarations)
  where
  constantName declaration = case declaration of
    CST.DeclValue fields → constantNamed fields
    _ → Nothing
  constantNamed fields
    | isConstant declarations fields = Just (identText fields.name)
    | otherwise = Nothing

-- | Every guarded right-hand side in a declaration: its own, those of its
-- | case arms, and those of every where, let and do-let binding. Blind
-- | spot: instance method bindings are not searched.
sitesIn ∷ CST.Declaration Void → Array Site
sitesIn declaration = topLevel declaration
  <> foldMapDecl visitor declaration
  where
  visitor = defaultMonoidalVisitor { onExpr = expressionSites }

-- | The bodies of every branch in a declaration: each case arm, each
-- | guard and both sides of each if.
branchBodies ∷ CST.Declaration Void → Array (CST.Expr Void)
branchBodies declaration = foldMap siteBodies (sitesIn declaration)
  <> foldMapDecl visitor declaration
  where
  visitor = defaultMonoidalVisitor { onExpr = ifBodies }

-- | The items of a separated list.
separatedItems ∷ ∀ item. CST.Separated item → Array item
separatedItems (CST.Separated separated) = Array.cons separated.head
  (map snd separated.tail)

-- | The items of a delimited, non-empty list.
delimitedItems ∷ ∀ item. CST.DelimitedNonEmpty item → Array item
delimitedItems (CST.Wrapped wrapped) = separatedItems wrapped.value

-- | The where blocks of a right-hand side: one, or one per guard.
wheresOf ∷ CST.Guarded Void → Array (CST.Where Void)
wheresOf guarded = case guarded of
  CST.Unconditional _ found → [ found ]
  CST.Guarded guards → map guardWhere (NonEmptyArray.toArray guards)
  where
  guardWhere (CST.GuardedExpr guard) = guard.where

-- | An argument of an application, unless it is a type argument.
termOf ∷ CST.AppSpine CST.Expr Void → Maybe (CST.Expr Void)
termOf spine = case spine of
  CST.AppTerm term → Just term
  _ → Nothing

topLevel ∷ CST.Declaration Void → Array Site
topLevel declaration = case declaration of
  CST.DeclValue fields → sitesOf false fields.guarded
  _ → []

expressionSites ∷ CST.Expr Void → Array Site
expressionSites expression = case expression of
  CST.ExprCase caseOf → foldMap armSites caseOf.branches
  CST.ExprLet letIn → foldMap bindingSites letIn.bindings
  CST.ExprDo block → foldMap statementSites block.statements
  CST.ExprAdo block → foldMap statementSites block.statements
  _ → []
  where
  armSites (Tuple _ guarded) = sitesOf true guarded

statementSites ∷ CST.DoStatement Void → Array Site
statementSites statement = case statement of
  CST.DoLet _ bindings → foldMap bindingSites bindings
  _ → []

sitesOf ∷ Boolean → CST.Guarded Void → Array Site
sitesOf arm guarded = Array.cons { guarded, arm }
  (foldMap whereSites (wheresOf guarded))

whereSites ∷ CST.Where Void → Array Site
whereSites (CST.Where found) = maybe [] fromBindings found.bindings
  where
  fromBindings (Tuple _ bindings) = foldMap bindingSites bindings

bindingSites ∷ CST.LetBinding Void → Array Site
bindingSites binding = case binding of
  CST.LetBindingName fields → sitesOf false fields.guarded
  CST.LetBindingPattern _ _ found → whereSites found
  _ → []

siteBodies ∷ Site → Array (CST.Expr Void)
siteBodies site = case site.guarded of
  CST.Unconditional _ found → armBody site.arm found
  CST.Guarded guards → map guardBody (NonEmptyArray.toArray guards)

armBody ∷ Boolean → CST.Where Void → Array (CST.Expr Void)
armBody arm (CST.Where found) = if arm then [ found.expr ] else []

guardBody ∷ CST.GuardedExpr Void → CST.Expr Void
guardBody (CST.GuardedExpr guard) = whereExpression guard.where

whereExpression ∷ CST.Where Void → CST.Expr Void
whereExpression (CST.Where found) = found.expr

ifBodies ∷ CST.Expr Void → Array (CST.Expr Void)
ifBodies expression = case expression of
  CST.ExprIf branches → [ branches.true, branches.false ]
  _ → []

-- | The names of the module's type synonyms for function types.
functionSynonyms ∷ Array (CST.Declaration Void) → Array String
functionSynonyms declarations = Array.mapMaybe synonym declarations
  where
  synonym declaration = case declaration of
    CST.DeclType head _ body → functionSynonym head body
    _ → Nothing

functionSynonym ∷ CST.DataHead Void → CST.Type Void → Maybe String
functionSynonym head body
  | isFunctionType [] body = Just (properName head.name)
  | otherwise = Nothing

properName ∷ CST.Name CST.Proper → String
properName (CST.Name { name: CST.Proper text }) = text

isFunctionType ∷ Array String → CST.Type Void → Boolean
isFunctionType synonyms signature = case signature of
  CST.TypeArrow _ _ _ → true
  CST.TypeConstructor name → Array.elem (properText name) synonyms
  CST.TypeForall _ _ _ inner → isFunctionType synonyms inner
  CST.TypeConstrained _ _ inner → isFunctionType synonyms inner
  CST.TypeKinded inner _ _ → isFunctionType synonyms inner
  CST.TypeParens (CST.Wrapped wrapped) →
    isFunctionType synonyms wrapped.value
  _ → false
