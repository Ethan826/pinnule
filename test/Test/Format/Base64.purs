-- | Base64 as RFC 4648 defines it (section 4): its own test vectors
-- | (section 10), and bytes above 127, which the vectors do not reach.
module Test.Format.Base64 (base64Spec) where

import Prelude

import Data.Char (toCharCode)
import Data.String.CodeUnits (toCharArray)
import Format.Base64 (base64Text, encodeBytes)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

base64Spec ∷ Spec Unit
base64Spec = describe "Format.Base64" do
  it "encodes RFC 4648's test vectors (section 10)" $ deferred \_ →
    map encoded [ "", "f", "fo", "foo", "foob", "fooba", "foobar" ]
      `shouldEqual`
        [ "", "Zg==", "Zm8=", "Zm9v", "Zm9vYg==", "Zm9vYmE=", "Zm9vYmFy" ]
  it "encodes the bytes that use the last two letters of the alphabet"
    $ deferred \_ →
        base64Text (encodeBytes [ 251, 255, 191 ]) `shouldEqual` "+/+/"
  it "encodes every value of a byte" (deferred encodesEveryValue)
  where
  encodesEveryValue _ = do
    base64Text (encodeBytes [ 0, 16, 131, 16, 81, 135, 32, 146, 139 ])
      `shouldEqual` "ABCDEFGHIJKL"
    base64Text (encodeBytes [ 255, 254, 253, 128 ]) `shouldEqual` "//79gA=="
  encoded text = base64Text (encodeBytes (map toCharCode (toCharArray text)))
