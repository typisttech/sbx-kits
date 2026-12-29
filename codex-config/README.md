# Codex configuration and review policy

The [configuration kit](codex-config.yaml) registers marketplaces, installs
plugins and supplies the sandbox's delegation and approval rules.
[ttstack](https://github.com/typisttech/tt-agent-plugins) supplies the
verification and independent review procedures.

## Enable ttstack

Use a marketplace revision that includes `ttstack`. Add these entries to
the kit's existing arguments in the consuming sandbox configuration.
Keep other marketplaces and plugins. Omit enabled IDs from `disabled_plugins`.

```yaml
args:
  plugin_marketplaces: |-
    typisttech/tt-agent-plugins
  plugins: |-
    ttstack@tt-agent-plugins
```

If the sandbox already registers a local checkout of the marketplace,
add only the plugin ID. The kit processes these arguments at installation.
A missing required skill blocks the affected step. The parent can still
continue unrelated work.

## Choose a model

The parent resolves model families at launch. Routine checks can use a
cheaper worker because the parent decides whether the evidence is sufficient.
The same approval policy applies whether a skill or the parent launches
the work. See the Delegation section of [the kit](codex-config.yaml) for
the current defaults.

| Request | Effect |
| --- | --- |
| "Verify the change." | Use the sandbox default for routine checks. |
| "Use Astra High for this review." | Approve this review and resumptions of the same assignment. |
| "Use Astra High for every review round on this PR." | Extend approval to later rounds on that PR. |
| "Use Sol Extra High for this fix." | Approve the fix. A separate review keeps its own model selection. |

The parent asks for explicit approval at or above Astra High or Sol Extra High.
A direct request already supplies that
approval. The parent asks before substituting a user-selected model and
discloses substitutions for unavailable defaults.

See the [glossary](GLOSSARY.md) and [decision on model policy](docs/adr/0001-keep-model-policy-in-the-sandbox.md).

## Keep concurrent work separate

The [worktree kit](../codex-worktrees/codex-worktrees.yaml) gives each
sandbox a host-backed worktree directory. The parent can reuse a clean
dedicated branch. Starting on main, working around unrelated edits or
running concurrent implementations calls for separate worktrees.

An independent review thread starts in the main checkout even when its
checks run in a detached worktree. This keeps the thread associated with
the repository while the reviewer examines the requested revision.
Worktrees and investigation artifacts stay available for follow-up until
you request cleanup.
