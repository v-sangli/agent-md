# 0016. Fragile remote hosts are reached through one persistent tmux session

Status: Accepted (2026-12-15)
Covers: `.claude/skills/tmux-control/SKILL.md` (Fragile Remote Hosts)
PR: https://github.com/v-sangli/agent-md/pull/13

## Context

On a GPU cluster reached over SSH, new connections failed far more often than an
established one. Agents kept opening one-shot `ssh`/`scp`/`rsync` calls and retrying them
in loops, which wasted turns and, on that cluster, made the connection problems worse. A
workspace that used the cluster had this as a rule in its `CLAUDE.md` and a `PreToolUse`
hook denying one-shot connections; the rule was lost when the workspace moved to this
template, because it named the host.

## Decision

The `tmux-control` skill carries the rule in a host-neutral form: for a host that its
`~/.agent-docs/` doc marks as fragile, every command runs inside one persistent local tmux
session holding the connection; no one-shot connections from the Bash tool; on a dropped
connection, reconnect once inside tmux and tell the user, with no retry loops. Host names
stay in `~/.agent-docs/` and, where a machine enforces the rule with a hook, in
`settings.local.json`.

## Consequences

A workspace adds a fragile host by writing its agent doc; no tracked file changes. A
machine that wants enforcement wires its own hook locally, keeping `settings.json`
advisory (ADR 0001).

## Enforced by

Nothing in the template. A machine may wire a local `PreToolUse` hook.
