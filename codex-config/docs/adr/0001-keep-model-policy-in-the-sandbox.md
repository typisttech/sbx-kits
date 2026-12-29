# Keep model policy in the sandbox

The same review procedure runs in environments with different models,
costs and approval requirements. Put the defaults and approval thresholds
in [Codex configuration](../../codex-config.yaml) so one policy covers
subagents and CLI launches, including launches from skills.

Hardcoding a reviewer or verification worker in ttstack would give that
task two sources of defaults. A change to the sandbox budget could then
leave an independent review using the old settings. The plugin passes
selected settings to Codex and leaves unspecified flags out.

The sandbox points to the skills for their invocation criteria and procedures.
This keeps the instructions that every task receives short. It also makes
installation part of rollout. If a required skill is missing, the parent
reports the block instead of silently changing the review procedure.

These rules guide agents. They do not enforce a spending limit in the CLI.
