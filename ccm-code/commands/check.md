---
description: Check that current API docs back the integration code you are about to write or review
argument-hint: [library-sdk-or-api]
---

Invoke the `api-docs-first` skill from this plugin for $ARGUMENTS (a library, SDK, or API
name). Report:

1. Exact installed version from the lockfile/manifest.
2. Docs source located (URL or file path) — or state that none was found.
3. The specific symbols/endpoints verified against those docs.
4. If no docs are accessible: a direct request to the user for a docs URL or file,
   and what you will NOT do until then (no integration code from memory).

5. When docs were located and symbols verified, ask via AskUserQuestion: "Write the
   integration against these verified docs now" / "Stop here — check only", recommending the
   one the request points at. On the first, ask before any code about what the request leaves
   open: what triggers the call, what people see when it fails, what it may cost. Headless:
   report only, with those questions listed.
