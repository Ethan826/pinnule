module Fixture.Rebuild where

unapplied = either (Left <<< show) Right -- expect: eliminator

shown result = either (Left <<< show) Right result -- expect: eliminator

built result = either Left (Right <<< build) result -- expect: eliminator

both result = either (Left <<< show) (Right <<< build) result -- expect: eliminator

chained result = either (Left <<< show) check result -- expect: eliminator

bound result = either Left check result -- expect: eliminator

piped result = either (show >>> Left) Right result -- expect: eliminator

qualified result = Either.either (Either.Left <<< show) Right result -- expect: eliminator

rebuilt result = case result of -- expect: eliminator
  Left failure → Left (explain failure)
  Right value → Right (summarize value)

continued result = case result of -- expect: eliminator
  Left failure → Left failure
  Right value → check value

reordered result = case result of -- expect: eliminator
  Right value → check value
  Left failure → Left failure

guarded result = case result of -- expect: eliminator
  Left failure → Left failure
  Right value
    | ready value → Right value
    | otherwise → retry value

lambda result = either (\failure -> Left (explain failure)) (Right <<< build) result -- expect: eliminator

lambdaParenthesized result = either (\failure → (Left (explain failure))) check result -- expect: eliminator

applied result = either (\failure → Left $ explain failure) Right result -- expect: eliminator

parenthesizedArm result = case result of -- expect: eliminator
  Left failure -> (Left (explain failure))
  Right value -> Right (summarize value)

appliedArm result = case result of -- expect: eliminator
  Left failure → Left $ explain failure -- expect: branch-shape
  Right value → check value

lambdaRecovering result = either (\failure → Right (recover failure)) check result

lambdaNested result = either (\(Problem failure) → Left failure) check result

lambdaOther result = either (\failure → report failure) check result

handled result = either explain summarize result

recovered result = either recover Right result

wrapped result = either (Decoded <<< Left) check result

merged result = either (Right <<< show) Right result

rightFirst result = either (Right <<< show) check result

recovering result = case result of -- expect: eliminator
  Left failure → recover failure
  Right value → Right value

threeArms result = case result of
  Left failure → Left failure
  Right true → yes
  Right false → no

nestedLeft result = case result of
  Left (Problem failure) → Left failure
  Right value → check value

leftWhere result = case result of
  Left failure → Left wrapped
    where
    wrapped = explain failure
  Right value → check value
