---
name: schedule
description: >-
  Finds open slots in the user's Google Calendar for a scheduling request
  from a recruiter or interviewer, offers them through `job:reply`, and once
  a time is confirmed puts an event on the user's own calendar with no guests,
  logs it in the company Status note and the Desk, and tells the interview
  coach the round is booked. Use when the user says "/job:schedule", "find
  times for <company>", "when am I free for a call", "book the screen", "they
  confirmed Tuesday", "put the interview on my calendar", or when `job:sweep`
  or `job:reply` meets a request for times. Do NOT use to accept or decline
  someone else's invite without the user's OK on that response, to invite
  anyone to an event, or to schedule anything outside the job search.
---

# Schedule

Turn "when are you free?" into offered times, and a confirmed time into a
calendar event and a record entry.

## Limits

- Nothing is sent, accepted or declined without the user's OK on that specific message.
- No applying or withdrawing on the user's behalf, and no sign-ups.
- Calendar events go on the user's own calendar only, with no guests.
- Facts about the user's work come only from their CV or resumes they sent.
- Private sources (coaching, health, family, finances, opinions of people) never go into a message.
- Opening a LinkedIn thread marks it read. That's fine as long as every thread opened ends up in the record (a Status bullet, a Leads row or a Desk line), so nothing read gets lost.

Accepting an invite someone else sent is a send: it needs the user's OK on
that response, like any message.

## Inputs

- **The request**: the thread asking for times, or the user's words. From it:
  who, how long, the window they gave, their time zone, the format (phone,
  video, onsite), and any times they proposed.

## Steps

### 1. Read the request and the record

Read the thread (`get_thread`, or the LinkedIn thread as in `job:sweep`
step 3) and the company's `Status.md`. Note what the user has already
offered on this thread, and how they usually offer times in the record
("Tue 01-06 or Wed 01-07, 9 am–4 pm PT"): their hours and their phrasing are
the model.

### 2. Find open slots

Use the Google Calendar connector.

1. `list_calendars` to get the user's primary calendar id (their own
   address).
2. `suggest_time` with `attendeeEmails` set to that one id only,
   `startTime` and `endTime` spanning the window (default: the next five
   business days, starting tomorrow), `durationMinutes` the call's length
   (default 30), and `preferences` with `excludeWeekends: true` and the hours
   the user has offered before (default `startHour: "09:00"`,
   `endHour: "17:00"`). Times are local, with no offset, unless the user named
   a time zone.
3. `list_events` across the same window to see what's around each slot: an
   interview already that day, travel, a block the user set. Leave room
   around existing interviews.
4. If the other side proposed times, check each against `list_events` and
   say which are free.

### 3. Offer

Offer two or three options, or a window, in the user's phrasing and time
zone, with the other side's time zone alongside when it differs. Hand the
text to `job:reply` to draft; it waits for the user's OK like any message.

### 4. When a time is confirmed

A time is confirmed when the other side confirms one the user offered, or the
user says so.

- **They sent a calendar invite.** The event is already on the calendar once
  accepted. Accepting is a send: put it on the Desk and accept with
  `respond_to_event` only on the user's OK. Don't create a second event.
- **No invite.** `create_event` on the primary calendar:
  - `summary`: `<Stage>: <Company> <Role> (<person>)`, for example
    `Recruiter call: Northwind Talent client, Senior ML Engineer (Jordan Rivera)`;
  - `startTime` / `endTime`: the confirmed time, local, no offset (set
    `timeZone` only if the confirmation named one);
  - `location`: the phone number or video link they gave, or the address;
  - `description`: who calls whom, the thread it was set in, and the name of
    the company's Status note;
  - **no `attendees`**, no `attendeeEmails`, no `addGoogleMeetUrl`.
- **Verify** with `get_event` (or `list_events` over that hour): the time is
  right and the attendee list is empty.

### 5. Record

In one vault write (`bin/vault-write begin` / `publish`, every path listed):

- **The company's `Status.md`**:
  ```markdown
  - 2027-01-06: Recruiter call booked for Wed 01-07, 10:00–10:45 am PT, with Jordan Rivera (Northwind Talent), by phone; Jordan calls. On <Name>'s calendar. (source: LinkedIn thread; calendar event)
  ```
- **`Job Search Status.md`**: the Live row's Stage and Next, the Desk's
  "Next 14 days", the request off "Replies owed", and one Log line.

### 6. Tell the interview coach

When the booking is an interview round (a screen, technical round, panel or
onsite, not an introductory recruiter call), the coach needs to know. The
coach reads each live company's `Status.md` at the start of every session, so
the bullet from step 5, with the round's type and date, is the note to the
coach; don't write state into the coach's own repo. Then offer the user a
coach session in the interview-prep repo
(`~/workspace/interview_prep_2026/main`) to prepare for that round, with the
date and the round type in the offer.

## Checks

- Every offered time was free on the calendar when offered.
- The event is on the user's own calendar with no attendees.
- No invite was accepted or declined without the user's OK on that response.
- The Status note, the Desk and the Live row show the booking.

## Stop conditions

- The request needs the user to book through a scheduling site that asks for
  a sign-up or terms: leave the booking to them, and record it once they say
  it's done.
- The confirmed time now clashes with something on the calendar: tell the
  user before recording it.
