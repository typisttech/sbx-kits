# Codex configuration

The Codex configuration kit covers project trust and the choices a parent agent makes when delegating work.

## Language

### Project trust

**Workspace**:
The root directory shared with the sandbox. A workspace can contain several projects.

**Project path**:
The location of a project relative to the **Workspace**. It can name a direct child such as `repo` or a nested directory such as `repo/packages/app`.

**Trusted project**:
A project whose local configuration Codex may load. A **Project path** identifies the directory granted trust, which can be narrower than an entire repository.

### Delegation

**Model policy**:
The defaults and approval requirements for choosing a model and reasoning effort for a task.

**Approval scope**:
The work for which the user authorized a model and reasoning effort. Resuming the same task and starting another review round are distinct decisions.

**Resumption**:
Continuation of an interrupted assignment with its existing context and **Approval scope**.
