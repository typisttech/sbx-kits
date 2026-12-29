# Prepare guidance before attaching Codex

sbx's startup hooks can run concurrently with the agent, and a disposable
stop/start probe on the current Codex workload showed that changes to the
managed profile persist. Use the existing runsetup hook after creation and
detached startup, before the first Codex session, rather than editing
guidance in an asynchronous startup hook or wrapping the agent executable.
If upstream text is not recognized, retain it and warn rather than risk
removing unrelated instructions.

See [Docker's kit composition guidance](https://docs.docker.com/sandboxes/kits/author/kit-sets/#check-combined-settings).
