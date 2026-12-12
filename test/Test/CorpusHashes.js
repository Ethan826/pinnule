// Test.CorpusHashes.sha256Hex: the SHA-256 of the text's UTF-8 bytes, as
// lowercase hex, so a drawing's bytes can be compared across runs.
import { createHash } from "node:crypto"

export const sha256Hex = (text) =>
  createHash("sha256").update(text, "utf8").digest("hex")
