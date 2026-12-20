---
name: reply
description: >-
  Drafts a reply to a recruiter, hiring manager or contact in the user's own
  voice, attaches the right resume PDF from a resume run when the reply needs
  one, and puts the draft where the user can approve it: email as a Gmail
  draft on the thread, LinkedIn quoted in full on the Desk of Job Search
  Status. On the user's OK for that message it sends (email through the Gmail
  connector, LinkedIn through Claude in Chrome), verifies the send, records it
  in the company Status note and sets a nudge-by date. Use when the user says
  "/job:reply", "draft a reply to <person>", "answer <recruiter>", "send it",
  "reply to the LinkedIn people", "follow up with <person>", or when
  `job:sweep` or `job:schedule` needs a draft. Do NOT use to build a resume
  (that is `/resume`), to judge a role (use `job:fit`), to find times (use
  `job:schedule`), or to apply, accept terms or sign up anywhere.
---

# Reply

Draft in the user's voice, wait for their OK on that exact message, send,
check it landed, and record it.

## Limits

- Nothing is sent, accepted or declined without the user's OK on that specific message.
- No applying or withdrawing on the user's behalf, and no sign-ups.
- Calendar events go on the user's own calendar only, with no guests.
- Facts about the user's work come only from their CV or resumes they sent.
- Private sources (coaching, health, family, finances, opinions of people) never go into a message.
- Opening a LinkedIn thread marks it read. That's fine as long as every thread opened ends up in the record (a Status bullet, a Leads row or a Desk line), so nothing read gets lost.

Approval is per message. "Send the replies" covers the drafts the user has
seen in this conversation, as they saw them; a draft changed after that needs
their OK again. A draft the user edited is sent as they edited it. A scheduled
run drafts and stops at step 6.

## Inputs

- **The thread**: a Gmail thread, a LinkedIn conversation (by the person's
  name), or a "Replies owed" item on the Desk.
- **What to say**, if the user said it. Otherwise draft the plain next step
  from the thread and the record, and let them react.

## Steps

### 1. Read the thread and the record

- Gmail: `get_thread` with `messageFormat: PLAIN_TEXT`. Note the last
  message's `id` and copy the sender's address from it (search results drop
  dots before the `@`).
- LinkedIn: open the conversation as in `job:sweep` step 3 and read
  `.msg-s-message-list` in 900-character chunks.
- The company's `Status.md` and the job's row in `Job Search Status.md`, so
  the reply matches what was already said and offered.

### 2. Learn the voice

Model the draft on the user's own sent messages, not on a template:

- Gmail `search_threads` with `query: "in:sent newer_than:90d"` and words
  from recruiting threads (`interview OR resume OR role OR recruiter`); read
  three to five with `get_thread`.
- The user's LinkedIn messages in threads already open, and replies quoted in
  `Status.md` notes.

Match their length, greeting, sign-off and directness. Recruiter replies are
usually short: interest, the attachment, times, one or two questions.

### 3. Gather the facts

Anything about the user's work comes from their CV or a resume they sent:
the resume run's `resume.md` for this job, sent pages in the vault's
`Career/Resume & Stories/Resumes/` (properties `status: sent`), or the public
CV. Nothing else. Don't read coaching notes, health, family or finance notes
to draft, and never put the user's opinions of people into a message.

Questions to ask the other side come from the record: what the Status note
or the fit read lists as unknown (team, level, whether a contract runs
through the agency, pay).

### 4. Times

If the reply offers or confirms times, get them from `job:schedule` (steps 1
to 3). Never offer a time without checking the calendar.

### 5. Pick the resume

Attach a resume only when the thread asks for one or the reply offers it.

```bash
ls -dt ~/workspace/resume/main/out/*<company-slug>* 2>/dev/null
```

Take the run for this job. Read its `report.md` (the fit line and the family
the page was written for) and check `resume.pdf` exists. Then look at the PDF
yourself before attaching it: open it with the Read tool and confirm it is
one page, for this company and role, readable, with the contact details in
the header. If anything is off, say what and don't attach it.

If no run exists, say so. A resume comes only from `/resume` (see `job:fit`,
"Handing off to /resume"); never attach a page built for a different job
without the user saying to.

The attachment's file name is `<First Last> Resume.pdf`, the user's name as
it appears in the resume's header. Copy it to a scratch folder under that
name:

```bash
S="${TMPDIR:-/tmp}/job-plugin/$(date +%Y%m%d)"; mkdir -p "$S"
cp ~/workspace/resume/main/out/<run>/resume.pdf "$S/<First Last> Resume.pdf"
shasum -a 256 "$S/<First Last> Resume.pdf"
```

If the session has its own scratchpad folder, use it instead: the browser
upload and the Gmail attachment can read only paths the session may read.

### 6. Draft

- **Email.** `create_draft` with `replyToMessageId` set to the last message's
  `id`, `to` set to the address copied from `get_thread`, and the text in
  `body` as plain text (no Markdown). For the resume, add one attachment with
  `filename: "<First Last> Resume.pdf"`, `mimeType: "application/pdf"` and
  `content` set to the file reference
  `sha256:<hash from shasum>:<absolute path of the copy>`. Keep the returned
  `viewUrl`.
- **LinkedIn.** No draft feature exists there, so the draft waits on the
  Desk, quoted in full, with the PDF named.

Write the draft onto the Desk under "Drafts waiting for your OK" (format in
`job:sweep`) and publish through `bin/vault-write`, unless `job:sweep` is
running this step; then the sweep writes it.

Show the user the exact text, the recipient, and the attachment, and ask for
their OK on that message. A scheduled run stops here.

### 7. Send, on the user's OK

#### Email

1. If the user edited the draft in Gmail, send their version as is. If they
   asked for a change in chat, make the change in a new draft (with
   `create_draft`; `update_draft` drops attachments) and show it again.
2. `send_message` with `draftId`.
3. Verify: `get_thread` and confirm the last message is from the user, has
   the text they approved, and lists the attachment.

#### LinkedIn

Use Claude in Chrome (`tabs_context_mcp`, `navigate`, `find`, `read_page`,
`computer`, `file_upload`, `javascript_tool`).

1. Open `https://www.linkedin.com/messaging/` and open the person's
   conversation. Check the name at the top of the thread is the right person.
2. **Attach the PDF first.** Use `file_upload` on the hidden file input that
   sits next to the "Attach a file" button, not the image input beside "Attach
   an image". Find it with `find` ("Attach a file" / file input) or
   `read_page`; the right input does not restrict `accept` to images. Pass the
   copy from step 5 (`<First Last> Resume.pdf`) in `paths`. Never click the
   button itself: that opens a native file picker the browser tools can't
   see. Wait until the attachment chip shows the file name.
3. **Type the message as one paragraph.** Click the message box
   (`.msg-form__contenteditable`) and type the approved text with no line
   breaks: Enter sends. If the approved text has paragraphs, join them with
   a space.
4. **Screenshot before sending.** Check the recipient, the full text, and the
   attachment chip. If anything differs from what the user approved, stop.
5. Click **Send**.
6. Replying to an InMail can pop a **"Share your contact info?"** dialog.
   Click **"No, don't share"** unless the user said otherwise; the resume
   already carries the contact details.
7. **Verify** by reading the thread's last message:
   ```js
   (() => { const items = document.querySelectorAll('.msg-s-message-list .msg-s-event-listitem'); return items[items.length - 1]?.innerText.slice(0, 900); })()
   ```
   It must be from the user, match the approved text, and show the PDF's
   name. If the selector finds nothing, read the end of `.msg-s-message-list`
   text instead. If the message isn't there, say so; never send twice.

### 8. Record

In one vault write (`bin/vault-write begin` / `publish`, paths listed):

- **The company's `Status.md`**: a bullet with the date and time, what the
  user said in a line, what was attached, and the source:
  ```markdown
  - 2027-01-05, 3:28 pm: <Name> replied on LinkedIn: interested, with the tailored resume attached, offering Tue 01-06 or Wed 01-07, 9 am–4 pm PT; asked which team it's with. Declined LinkedIn's prompt to share contact info. (source: LinkedIn thread)
  ```
- **`Job Search Status.md`**:
  - the job's Live row: Latest and Next;
  - a lead the user replied to with interest moves from Leads to Live;
  - the Desk: the draft comes off "Drafts waiting" and the reply off
    "Replies owed";
  - a message the user sent first (no reply yet in the thread) gets an
    Outreach row with nudge-by 10 days after sending, unless the record sets
    another default;
  - one Log line.

Then tell the user what was sent, to whom, on which channel, with which
attachment, and the nudge-by date.

## Checks

- The user approved this exact message, and what went out matches it.
- The send was verified by reading the thread back.
- Every fact about the user's work is on their CV or a page they sent.
- The PDF was opened and checked before it was attached.
- Status note and Job Search Status were updated in the same publish.

## Stop conditions

- No OK on this message: keep it as a draft.
- The thread asks the user to apply through a portal, accept terms or sign
  up: say so and leave it to them.
- The screenshot before Send shows anything other than the approved message
  and attachment: stop and show the user.
- The send can't be verified: report that, and don't retry the send.
