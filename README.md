# NJ Campus Calendars — Spring 2027

Three subscribable calendars covering the Spring 2027 semester (January 1 – May 31, 2027) at New Jersey universities. Compiled from official university sources only.

These feeds **replaced the Fall 2026 calendars at the same URLs** on 2026-12-17. If you were already subscribed to one of these three, you don't need to do anything. The Rutgers–Newark, NJIT, Essex County College, Rider and Middlesex College feeds were retired on the same date.

| School | File | Events |
|---|---|---|
| Rutgers–New Brunswick | `rutgers-new-brunswick.ics` | 50 |
| Princeton | `princeton.ics` | 67 |
| TCNJ | `tcnj.ics` | 47 |

**164 events total**, including 6 recurring weekly series at Princeton.

## What's in them

Three categories per school:

- **Campus life**: spring welcome events, research showcases, departmental programming (materials science especially), large lectures and concerts
- **Academic dates**: first day of classes, add/drop, withdrawal, spring break, reading days, finals, commencement and convocations
- **Outreach access**: spring career fairs with fees and deadlines, tabling policies, sponsorship routes

University-run events only. Events hosted by student religious organisations, independent chaplaincies, campus ministries or outside churches are deliberately excluded. Programming run by a university department stays in, including Offices of Religious Life. That's why Princeton's ORL services and Jazz Vespers appear.

Every event title is prefixed `[MAJOR]` or `[minor]` by scale, then the school abbreviation. Each description holds the scale, a summary, an outreach note where relevant, and the source URL.

Times are stored in UTC and display correctly as US Eastern. The generator is DST-aware: events before March 14, 2027 use EST, and events from then on use EDT. Weekly series are split at that date so they don't drift by an hour.

## Subscribe in Google Calendar

Open `index.html` for one-click subscribe links, or: Google Calendar → **Other calendars** → **+** → **From URL** → paste the `.ics` URL → **Add calendar**. Then rename it (three dots → Settings), because Google names subscribed calendars after the URL.

## Things to know

**Google polls external feeds slowly**: typically once every 24 hours, sometimes less. Updates pushed on Sunday morning may not appear until Monday or Tuesday.

**Subscribed calendars are read-only.** Copy an event to your own calendar to annotate it.

**Spring coverage is thin in December, by necessity.** Spring involvement fairs at all three schools, Princeton's HireTigers employer deadline and fee, Rutgers Day hours, and TCNJ's COSA schedule were all unpublished as of 2026-12-17. Where a schedule doesn't exist, there's no event rather than a guess.

**These update themselves.** A scheduled task re-checks all three schools every Sunday morning and republishes here if anything changed. See [PUBLISHING.md](PUBLISHING.md).

## Regenerating

Event data lives in `Project Resources/semester_events.py`; `gen_ics.py` builds the files. Extend the data tables; don't hand-edit the `.ics` files. UIDs are content-hashed from school + title + start date, so they stay stable across regenerations.

## Sources

Every event links to its source in the description field. Primary sources: the Rutgers registrar and department event calendars, the Princeton Registrar and Office of Religious Life iCal feeds, TCNJ's Trumba academic and campus feeds, and each school's career services pages.

Converted to Spring 2027 on 2026-12-17.
