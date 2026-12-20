---
name: fit
description: >-
  Gives a quick fit read on one lead or posting against the user's Job Search
  Criteria, Resume Positioning and cards: strong, plausible, stretch or pass,
  the reason in one line, and any open question for the recruiter. Costs no
  resume run. Also records the user's call on a lead (pursue, pass or ignore)
  and, on pursue, saves the posting where `/resume` expects it and hands off
  to `/resume`. Use when the user says "/job:fit", "is this a fit", "should I
  bother with this one", "what do you think of this role", "pursue <lead>",
  "pass on <lead>", or when `job:sweep` needs a fit read for a new lead. Do
  NOT use to build or tailor a resume (that is `/resume` in the resume repo,
  whose report gives the full fit line for a job being pursued), to draft a
  reply (use `job:reply`), or to decide for the user whether to apply.
---

# Fit

A quick, honest read on whether a role is worth the user's time, and the
bookkeeping when they decide.

## Limits

- Nothing is sent, accepted or declined without the user's OK on that specific message.
- No applying or withdrawing on the user's behalf, and no sign-ups.
- Calendar events go on the user's own calendar only, with no guests.
- Facts about the user's work come only from their CV or resumes they sent.
- Private sources (coaching, health, family, finances, opinions of people) never go into a message.
- Opening a LinkedIn thread marks it read. That's fine as long as every thread opened ends up in the record (a Status bullet, a Leads row or a Desk line), so nothing read gets lost.

A fit read informs. It never decides whether the user applies, and it never
fills the "Call" column.

## Inputs

- **The role**: a Leads row, a message (Gmail thread or LinkedIn thread), a
  posting URL, or pasted text. If it's a URL, fetch it; if the page can't be
  fetched, ask the user to paste the text.

## What it reads

Find each note by name, searching the whole vault; the user moves notes.

```bash
V=~/workspace/knowledge-vault/main
find "$V" -name 'Job Search Criteria.md' -not -path '*/.writes/*'
find "$V" -name 'Resume Positioning.md' -not -path '*/.writes/*'
find "$V" -type d -name 'Cards' -not -path '*/.writes/*'
```

- **Job Search Criteria**: the user's rules for a fit or a pass: role
  families, level, pay floor, location and remote rules, contract versus
  full-time. Hard rules there decide a pass.
- **Resume Positioning**: who the user is and which work is their best, in
  their words.
- **The cards**: one note per piece of work. Read their titles and
  frontmatter, then open the few that match the posting's core asks.
- **The company's `Status.md`**, if the firm is already in the record, and
  the Off the table rows: a past "Company declined: wants X" is evidence.

If Job Search Criteria doesn't exist yet, say so, read from Positioning and
the record alone, and mark the read "provisional". Never write or change the
Criteria note; propose an exact change to the user if the read exposes a gap.

## Steps

### 1. Pull out what the role asks

From the posting or message, in a few words each: function (what the job
does day to day, not just its title), level, must-haves, location and remote
terms, pay if given, contract or full-time, and who is asking (in-house or an
agency, and whether the client is named).

### 2. Grade it

| Grade | Means |
|---|---|
| Strong | The core asks are work the user has done, at the level asked, and nothing breaks a hard rule in Criteria |
| Plausible | Most core asks are covered; one is thin or unclear (level, a domain, a tool) |
| Stretch | The function or level is a reach: the work is adjacent, not the same |
| Pass | It breaks a hard rule in Criteria (pay floor, location, contract terms, role family the user ruled out) |

Read the user's work generously, as the function the role is for: work they
led across teams is program work; a model they shipped is engineering. A
posting's duties are the job once hired, not gaps. Name a gap only when no
real work shows it.

### 3. Write the read

One line: the grade, the reason (the strongest match, and the gap or rule
that decides it), and at most one open question for the recruiter when the
answer would change the grade.

> Plausible: the ranking and experimentation cards match the core asks; the level isn't stated. Ask: is this senior or staff, and which team?

> Pass: hybrid three days in a city outside the location rules in Criteria.

Missing pay or an unnamed client is an open question, never a pass on its own.

### 4. Record it (leads only)

If the role is a Leads row, put the read in its Fit cell through
`bin/vault-write begin` / `publish` (see "Writing" below). When `job:sweep`
asked for the read, hand it back instead; the sweep writes it with the rest.
For anything else, just tell the user.

## Recording the user's call

When the user decides on a lead, record it in one vault write.

- **Pursue.** Move the row to Live (stage "Recruiter conversation" or
  whatever the source shows). Create the company folder if it's missing, its
  `Status.md`, and the job folder with the posting:
  - job folder: `Career/Companies/<Company>/<Role - YYYY-Mon>/`, the month the
    engagement began. For an agency's unnamed client, the company folder is
    `<Agency> Client (<domain>)`, as the record already does.
  - posting: `JD - <Company> <Role>.md` in that folder, frontmatter
    `author: claude` and today's `date:`, the posting text as given. The name
    must be unique across the vault; add what tells two apart if it's taken.
  - `Status.md`: frontmatter `author: claude` and `date:`, a `# <Company> status`
    heading, the `## <Role - YYYY-Mon>` heading, `- JD on file.`, then the
    lead's events as dated, sourced bullets (from the Leads row's source).
  Then hand off to `/resume` (below).
- **Pass.** Move the row to Off the table: today's date, the firm, the role,
  `By: <user's first name>`, and the reason they gave, or the fit read if they
  gave none.
- **Ignore.** Remove the row from Leads. The Log line records it.

Each also gets a Log line in `Job Search Status.md`, and the counts line
changes to match.

## Handing off to /resume

This plugin never builds a resume. Once the posting is published in the
vault, the resume run is `/resume` in `~/workspace/resume/main` with the
posting's absolute path in the vault's `main` checkout:

```
/resume "/Users/<you>/workspace/knowledge-vault/main/Career/Companies/<Company>/<Role - YYYY-Mon>/JD - <Company> <Role>.md"
```

The router session launches it as an agent in its own workspace in the resume
repo. If this session isn't the router, give the user that command and stop.

When the run is done, read back `~/workspace/resume/main/out/<run>/report.md`
and confirm `out/<run>/resume.pdf` exists. Its fit line (strong, plausible or
stretch, with two facts) replaces the quick read for that job. Record it:

```markdown
- 2027-01-05: Resume built: [[Resume - Northwind Fintech Senior ML Engineer]] (resume run `out/2027-01-05-northwind-senior-ml-engineer`). Fit: plausible. (source: resume run)
```

## Writing

All vault writes follow the vault's `AGENTS.md`:

```bash
cd ~/workspace/knowledge-vault/main
eval "$(bin/vault-write begin | sed 's/^/local_/')"
# edit only under $local_vault
bin/vault-write publish "$local_token" -m "vault: <what changed>" -- <every path touched>
```

Never edit `main/`. If `publish` exits 3, stop and report the PR and worktree.

## Checks

- The grade is one of the four, with a one-line reason that names real work
  or a real rule.
- No fact about the user came from anywhere but their CV, cards or pages they
  sent.
- The Call column was filled only with what the user said.

## Stop conditions

- The posting can't be read: ask for the text.
- The user asks to apply: say this plugin doesn't apply on their behalf, and
  point to the posting's link.
