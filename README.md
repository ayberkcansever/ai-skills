# ai-skills

![ai-skills — agent skills for Cursor & Claude Code](assets/banner.png)

[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Made for Cursor](https://img.shields.io/badge/made%20for-Cursor-4b8bf5.svg)](https://cursor.com)
[![Made for Claude Code](https://img.shields.io/badge/made%20for-Claude%20Code-d97757.svg)](https://claude.com/product/claude-code)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](https://github.com/ayberkcansever/ai-skills/pulls)

Reusable AI agent skills I use day-to-day, organized by category.
Each skill is one folder (`SKILL.md` plus any scripts, references, or
templates). The same folders install into **Cursor** and **Claude Code**.

## Quick start

**Cursor:**

```bash
git clone https://github.com/ayberkcansever/ai-skills.git
mkdir -p ~/.cursor/skills
cp -r ai-skills/learning/* ~/.cursor/skills/
ln -s "$PWD"/ai-skills/sdlc/* ~/.cursor/skills/   # symlinked so retro-build can commit skill edits
```

**Claude Code:**

```bash
git clone https://github.com/ayberkcansever/ai-skills.git
mkdir -p ~/.claude/skills
cp -r ai-skills/learning/* ~/.claude/skills/
ln -s "$PWD"/ai-skills/sdlc/* ~/.claude/skills/   # symlinked so retro-build can commit skill edits
```

Upgrading from the earlier chain? Remove its skills from your skills folder
(and any flat `~/.claude/commands/*.md` ports) so old slash commands don't
linger: `brainstorm`, `interview-plan`, `write-plan`, `execute-plan`,
`git-worktrees`, `graph-retro`, `thermo-nuclear-code-quality-review`.

Or install a single skill — each category section below lists its skills and
how they chain together.

## Categories

| Category | What it covers |
|----------|----------------|
| [`sdlc/`](#sdlc--software-development-lifecycle) | From idea or ticket to merged, maintainable code — plan, implement, review, retro. |
| [`learning/`](#learning--continuous-learning-loop) | Decide what to learn next, then actually learn it — radar scans feeding topic briefs. |

---

## `sdlc/` — software development lifecycle

![sdlc — prepare-plan, implement-plan, review-build, retro-build, and view-plan on demand](assets/banner-sdlc.png)

Agentic coding fails the same ways over and over. Each skill in this chain is
built around a counter:

- **Agents transcribe instead of discovering.** `prepare-plan` reads the
  ticket and the codebase *before* asking anything, then asks only what
  would change the plan — in plain language, with a recommendation.
- **Agents overclaim.** `implement-plan`'s orchestrator re-runs every task's
  gate itself before ticking a checkbox, and breaks each changed line the way
  a real bug would to see a test fail — a subagent's "done" is a claim, not
  evidence.
- **Agents work one task at a time in your checkout.** Every plan runs in its
  own worktree, in waves: everything whose dependencies are met and whose
  files don't overlap goes out together.
- **Reviews go stale.** `review-build` runs in a fresh read-only context and
  pins its verdict to the reviewed commit SHA; a later code commit re-opens
  the gate.
- **Agents never learn.** `retro-build` mines each shipped plan for drift
  notes, blockers, and review findings, and proposes amendments — and
  deletions — applied only after human approval.

The skills state goals and constraints rather than step-by-step procedure:
strong models follow them without it, and extra procedure costs tokens and
creates contradictions between skills. Four chain skills plus an on-demand
`view-plan`, about 1,000 lines in total; each skill fits whole in the
post-compaction re-injection budget.

**Cursor and Claude Code.** The skills ask through the host's question
dialog (`AskUserQuestion` / `AskQuestion`), run waves and the reviewer as
fresh subagents (Agent tool / Task tool), and find sibling skills from their
own folder. Claude Code fills in `$ARGUMENTS` and `${CLAUDE_SKILL_DIR}` and
forks `/review-build` into a read-only subagent by itself; in Cursor the
skills read the input from your message and launch that subagent themselves.

### Skills

| Skill | What it does |
|-------|--------------|
| `prepare-plan` | Idea or ticket → spec and plan. Discovery (code, consumers, domain states), edge scenarios asked one by one plus a pre-mortem, quirk batches, batched questions with recommendations, `spec.md` with provable decisions and a coverage checklist, **backward compatible by default** (expand → migrate → contract; mixed-version and rollback safe), task plan **without pre-written code**, task gates kept to each task's own tests and slow checks gathered in one Release checks task. Lanes: short / standard (standard adds the scenario batches and a fresh-eyes check). |
| `implement-plan` | Plan → reviewed branch. One worktree per plan at `.worktrees/<plan>` under the main checkout (never the main checkout itself, so plans run in parallel; found again by that path on resume), parallel waves of fresh subagents bound by test-first / simplicity / SOLID / compat rules, orchestrator gate re-runs, a mutation check that breaks each changed line the way a real bug would and needs a test to fail, path-scoped per-task commits, three checks at their own steps (task tests per task, a fast check per wave, release checks once, in parallel with the first review), then the review loop; `light finish` skips the release checks and the review when the user asks. The repo's `CLAUDE.md` / `AGENTS.md` names the commands. |
| `review-build` | Read-only reviewer in a clean context: spec conformance, simplify, design, merge safety (compat, rollback, migrations, performance). `ship` pinned to the reviewed SHA (a clean rebase keeps it); it accepts a release run from an earlier SHA that still covers HEAD. |
| `view-plan` | On demand only. Draws a plan as one page a person takes in at a glance: the change as a before / after toggle, business and technical flows as simple animated drawings, and the product's real screens (click to enlarge). Never changes the spec or plan; reports anything drawing it exposed. Publishes as a private Artifact where the host has one. |
| `retro-build` | Post-merge signal mining — and **deletion proposals**, so the skills shrink as models improve. Each retro appends to `sdlc/retro-log.md` and commits approved edits as `retro(<plan>)`. |

### Flow

User-facing path is **prepare-plan → implement-plan**, then **retro-build
after merge**. `review-build` is nested in implement-plan, not an extra slash
command.

```mermaid
flowchart LR
    P["/prepare-plan<br/><i>spec + plan, no code</i>"] -->|"plan-approved<br/>then a fresh session"| I
    I["/implement-plan<br/><i>.worktrees/#lt;plan#gt;, waves</i>"] --> R["review-build<br/><i>fresh read-only context</i>"]
    R -->|"fix-first → R tasks"| I
    R -->|"ship @ SHA"| PR(["PR ready"])
    PR -.->|"merged + deployed"| T["/retro-build"]
    T -.->|"approved amendments + deletions"| S[("skills repo")]
    P -->|"writes"| D[("docs/plans/#lt;plan#gt;/<br/>spec.md · plan.md")]
    D -.->|"read by every skill"| I
    D -.->|"on demand"| V["/view-plan<br/><i>the plan as one page of pictures</i>"]
```

Pick the entry point that fits the task:

- **`prepare-plan`** — any change, from a ticket key or a one-line idea. Picks
  the short or standard lane and stops for approval after the spec and again
  after the plan.
- **`implement-plan`** — a `plan-approved` plan, in a fresh session. In the
  Claude desktop app it starts that session itself and continues there
  (`--here` keeps it in the current one); elsewhere start one first. It posts
  a status line at every step and relays the subagents' progress from
  `docs/plans/<name>/progress.log` (`tail -f` it to watch them yourself).
  Re-run it with the same name to resume; it reconciles the plan's
  checkboxes with `git log`.
- **`review-build`** — standalone only after a manual dev session or before a
  PR; implement-plan already runs it until `ship`.
- **`view-plan`** — any plan, any time, when you want to see it rather than
  read it: before approving, or to show someone else. Skip it for basic plans.

**State lives in one gitignored folder, not the chat.** prepare-plan names
the plan (ticket key or a short name) and writes `docs/plans/<name>/spec.md`
and `plan.md` under the **main checkout** (even from a linked worktree, so
the folder outlives worktree cleanup); the folder is added to
`.git/info/exclude` and never committed. After planning, run
`/implement-plan <name>` in a fresh session (the desktop app opens one for
you); without a name the skills fall back
to the plan used in this session, then the branch name. Everything a later skill
needs — answers, assumptions, open questions, approvals (`**Status:**`),
review findings (`R<c>.<n>`), release steps — is in those two files.

After merge and deploy, remove the plan's worktree
(`git worktree remove .worktrees/<plan>`) and run `/retro-build <plan>`; the
plan folder stays for the retro. It is not the next command after
implement-plan.

### Notes

- **Install by symlink, not copy** (see Quick start). `retro-build` resolves
  the links back to this repo so every approved edit is a revertible commit
  with its evidence; a copied install makes it ask for the repo path.
- **Run the long ones as a Custom Mode in Cursor.** A `/skill` invocation
  attaches to one message; when the conversation is summarized, Cursor folds
  earlier skills into the summary and the agent can stop applying them.
  `prepare-plan` and `implement-plan` run long enough for that. Start them
  with **Option+Enter** (Mac) / **Alt+Enter** (Windows) from the `/` menu —
  "Use as Mode" — so the skill stays in context every turn (`icon` / `color`
  in their frontmatter are the mode's badge; Claude Code ignores them).
  Either way the state is on disk, and the skills re-read it after a
  compaction.
- **The earlier chain** (`brainstorm`, `interview-plan`, `write-plan`,
  `execute-plan`, `git-worktrees`, `thermo-nuclear-code-quality-review`,
  `graph-retro`) spelled out procedure step by step for weaker models. It is
  kept at the `sdlc-v1.1` git tag — `git worktree add ../ai-skills-v1
  sdlc-v1.1` checks it out beside this one. Don't mix chains on one ticket.
- implement-plan adds `.worktrees/` and prepare-plan adds `docs/plans/` to
  `.git/info/exclude` — nothing to add to `.gitignore`.
- implement-plan copies untracked build inputs (`.env`) into the worktree.
  Keep them gitignored: review-build refuses to review a dirty tree.
- In a Claude desktop worktree session (`.claude/worktrees/<name>`), the plan
  folder and `.worktrees/<plan>` sit under the main checkout, outside the
  session's directory, so edits there may prompt for permission. Run the
  chain from the main checkout, or `/add-dir` the main checkout.
- review-build uses the strongest model the subagent tool offers; pin one
  with its `review-model:` line. Independence comes from the fresh context,
  not a different model.
- `retro-build` proposes deleting rules with no signal in the last five
  retros. Deletions are trials committed with `retro-prune`; if the signal
  comes back, revert that commit.

---

## `learning/` — continuous learning loop

![learning — continuous learning loop](assets/banner-learning.png)

A chain aimed at the engineer rather than the ticket: decide **what** to learn
next, then actually learn it — with the output of one skill feeding the other
in both directions.

### Skills

| Skill | What it does |
|-------|--------------|
| `tech-radar` | Answers "what should I learn next?" for a principal software + AI engineer. A deterministic stdlib crawler (`scripts/scan_feeds.py`, driven by an editable `feeds.toml` registry of ~86 feeds — AI labs, cloud/platform, every major language, databases, famous framework releases, production engineering blogs, security, observability, web platform, HN consensus plus a sub-threshold discovery band, Lobsters, endoflife.date) pulls the window into a dated intake split into reviewable items and auto-dropped ones with reasons on disk; novelty and security patterns can never be auto-dropped. The agent dispositions 100% of the reviewable set (keeps + coded drops in `triage.json`), confirms adoption evidence, merges a calendar-expiring watchlist (`quiet_expiry_days`, with optional `review_after`), and places every candidate on a Thoughtworks-style radar — four quadrants (Techniques / Platforms / Tools / Languages & Frameworks) × four rings (Learn / Try / Watch / Skip) — rendered as an interactive SVG radar with numbered blips and per-blip writeups. Whole-landscape balance enforced (AI one strand, not the default). The Learn ring is the learn-next answer. Supports full scans and quick watchlist-update scans. |
| `learn` | Learns one topic to a correct 101 level in minimal time. Researches recent primary sources, produces a brief (101 mental model, what changed, verdict) saved to a searchable HTML library, then offers a learn path, a run-and-observe hands-on lab (code ships complete and verified; you predict, run, and explain back), and a quiz. |

### Flow

The two share one library (`~/Documents/tech-briefs/`): briefs produced by
`learn` are the radar's dedupe memory, and each scan's ranked picks are the
learn skill's input queue. The radar also keeps a persistent watchlist between
scans (candidates too real to discard but not yet Learn-rankable — calendar
expiry, not scan-count), and rotates its manual sources and wildcard searches
based on the previous scan's coverage.

```mermaid
flowchart LR
    F[("feeds.toml<br/>~86 feeds")] -->|"scan_feeds.py<br/>(crawl + auto-drop)"| R["/tech-radar<br/><i>what to learn?</i>"]
    R -->|"Learn-ring blips"| B["/learn<br/><i>learn one topic</i>"]
    B -->|"brief + lab + quiz"| L[("brief library<br/>~/Documents/tech-briefs/")]
    L -.->|"dedupe memory +<br/>rotation"| R
    W[("watchlist.json<br/>promote-when + calendar expiry")] -.-> R
    R -.-> W
    H[("feed_health.json<br/>consecutive errors")] -.-> R
```

### Notes

- Output goes to `~/Documents/tech-briefs/` (briefs, radar scans, intake files —
  `titles.txt` / `drops.txt` / `.json` / `triage.json`, watchlist,
  `feed_health.json`, and a self-rebuilding `index.html`) — never into the
  current repo.
- The radar's coverage is a registry edit, not a prompt edit: add or drop a
  source by editing `feeds.toml`; the crawler and skill pick it up unchanged.
  Sources without machine-readable feeds are `type = "manual"` entries the
  agent covers with a search hint, so nothing is silently skipped. Broken or
  truncated feeds are reported (and consecutive failures remembered in
  `feed_health.json`) rather than skipped quietly.
- Auto-drop rules live in `scripts/scan_feeds.py` and are covered by
  `scripts/test_scan_feeds.py` — change a pattern, run the tests.
- `tech-radar` expects `learn` installed as a sibling in the same skills
  directory — install both together. Scripts run from this skill's folder,
  not the project cwd.

---

## Layout

```
ai-skills/
├── sdlc/                    # plan → implement → review → retro
│   ├── prepare-plan/        # SKILL.md
│   ├── implement-plan/      # SKILL.md
│   ├── review-build/        # SKILL.md
│   ├── retro-build/         # SKILL.md
│   ├── view-plan/           # SKILL.md, template.html, build.py
│   └── retro-log.md         # one entry per retro, written by retro-build
├── learning/                # what to learn next, then learn it
│   ├── tech-radar/          # SKILL.md, feeds.toml, scripts/, references/, assets/
│   └── learn/               # SKILL.md, brief / lab / notes templates, scripts/
├── assets/                  # README banners; banner-sdlc.py renders banner-sdlc.png
├── CLAUDE.md                # how this repo is worked on (trunk-based, straight to main)
├── LICENSE                  # MIT
└── README.md
```

Every skill is `<category>/<skill>/SKILL.md`, with its scripts, references,
and templates beside it. Adding a category is additive: a new folder, a new
README section, a new banner — existing categories stay untouched. The sdlc
banner is generated: edit and run `python3 assets/banner-sdlc.py` (needs
Chrome).

## Credits

The `sdlc/` chain descends from an earlier one (tag `sdlc-v1.1`) whose
planning and brainstorming skills were adapted from the open-source
[Superpowers](https://github.com/obra/superpowers) project (MIT).

## License

MIT — use, adapt, and share freely.
