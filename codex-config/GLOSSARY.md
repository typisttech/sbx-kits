# Codex configuration

The Codex configuration kit lets you choose which projects Codex trusts in a sandbox.

## Language

**Workspace**

The root directory shared with the sandbox. A workspace can contain several projects.

**Project path**

The location of a project relative to the **Workspace**. It can name a direct child such as `repo` or a nested directory such as `repo/packages/app`.

**Trusted project**

A project whose local configuration Codex may load. A **Project path** identifies the directory granted trust, which can be narrower than an entire repository.
