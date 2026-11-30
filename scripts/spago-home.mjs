// Loaded into spago's Node process through scripts/spago.mjs. Spago 1.0.4 has
// no cache override on macOS, so this points its home, and with it the
// package cache, at .build/home under the working directory. It is scoped
// to that one process. Taken from Waxwing's scripts/cache.mjs.

import os from "node:os"
import { syncBuiltinESMExports } from "node:module"
import { resolve } from "node:path"

os.homedir = () => resolve(".build/home")
syncBuiltinESMExports()
for (const key of ["XDG_CACHE_HOME", "APPDATA", "LOCALAPPDATA"]) {
  delete process.env[key]
}
