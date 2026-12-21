# job

A Claude Code plugin that runs the upkeep of a job search: it reads the inbox,
LinkedIn messages and the calendar, keeps the record in a personal knowledge
vault current, drafts replies, and books calls. Nothing goes out without the
user's OK on that message.

| Skill | What it does |
| --- | --- |
| `/job:sweep` | Read Gmail, LinkedIn and Calendar since the last sweep and update the record |
| `/job:fit` | Give a quick fit read on one lead or posting |
| `/job:reply` | Draft a reply, and send it once the user approves that message |
| `/job:schedule` | Find open slots, offer them, and log a confirmed time on the user's own calendar |
| `/job:linkedin` | Read and sort LinkedIn messages through the Paseo browser, and send one on the user's OK |

The design is in [`docs/specs/2026-12-20-job-desk.md`](docs/specs/2026-12-20-job-desk.md).

## Requirements

**As published, this plugin works only with Mike's own vault and resume
tooling.** It holds procedure only: no names, companies, messages or criteria.
Everything about the search is read from the vault at run time. The paths and
helpers below are assumed, not shipped here, and both repositories are
private.

- **The vault**, a git repository checked out at
  `~/workspace/knowledge-vault/main`, with its `AGENTS.md` contract and its
  `bin/vault-write` helper, which writes in a temporary worktree and publishes
  through a pull request. The skills read and write:
  - `Career/Companies/Job Search Status.md`, the one page for the whole
    search, with the Desk, Leads and Outreach sections the skills keep;
  - `Career/Companies/<Company>/Status.md`, one per company, a dated and
    sourced bullet for every event;
  - the `Job Search Criteria` and `Resume Positioning` notes and the cards,
    which `fit` reads and never writes.
- **The resume repository** at `~/workspace/resume/main` and its `/resume`
  command. This plugin never builds a resume; it hands a posting to `/resume`
  and reads back the run's `report.md` and `resume.pdf`.
- **Connectors:** Gmail and Google Calendar. For LinkedIn, the Paseo desktop
  app running with its browser tools on and its browser signed in to
  LinkedIn (Claude in Chrome works as a fallback). Without either, `sweep`
  skips LinkedIn and says so. Unattended scheduled use of the Paseo browser
  is unverified.

## Limits every skill keeps

- Nothing is sent, accepted or declined without the user's OK on that specific message.
- No applying or withdrawing on the user's behalf, and no sign-ups.
- Calendar events go on the user's own calendar only, with no guests.
- Facts about the user's work come only from their CV or resumes they sent.
- Private sources (coaching, health, family, finances, opinions of people) never go into a message.
- Opening a LinkedIn thread marks it read. That's fine as long as every thread opened ends up in the record (a Status bullet, a Leads row or a Desk line), so nothing read gets lost.

## Install

```bash
claude plugin marketplace add Jollyhrothgar/job-plugin
claude plugin install job@job-plugin
```

To try a working copy without installing: `claude --plugin-dir .`

## Before every push

This repository is public. Run the privacy check and push only when it passes:

```bash
scripts/check-public.sh
```

It fails on any email address or phone number in a tracked file, and on any
term in `~/.config/job-plugin/denylist.txt`, a local file that is never
committed (one term per line; `#` starts a comment). Without that file it
checks only emails and phone numbers and prints a warning.
