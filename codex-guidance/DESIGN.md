# Design principles

- Context is expensive. Inline only generally useful facts and route detailed
  guidance on demand.
- Preserve the original rather than rewrite it. Extract verbatim reference
  sections from the live upstream profile.
- Own only our change. Remove only the two recognized upstream bodies; retain
  user-authored instructions, other kit guidance and the Kits index.
- Prefer correctness over saving tokens. Warn and preserve unrecognized
  guidance or a damaged prepared state rather than guessing.
- Prefer explicit sequencing over timing tricks. Prepare with runsetup
  before the first agent session, without a startup race or agent wrapper.
- Make preparation recoverable and repeatable. Keep an unindexed upstream
  backup and prepare references before atomically updating the profile.
- Claim only what was verified. CI checks conformance; a manually run
  disposable SBX test checks lifecycle behavior.
