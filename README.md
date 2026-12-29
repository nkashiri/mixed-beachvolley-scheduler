# Beach Volleyball Scheduler

A single, self-contained web page (`index.html`) that builds a **fair 2-vs-2 round-robin schedule** for a
beach volleyball tournament, then runs the tournament day with you: live match status, scores, individual
standings and heatmaps that show the schedule is balanced.

- **No install, no server of your own.** It is one HTML file with plain JavaScript that runs in your browser, offline too.
- **Two tournament types:** *two categories* (mixed pairs, e.g. men + women) or *one category* (open pairs from a single pool).
- **Live view for players and spectators (optional):** publish the tournament and share a link; visitors watch the
  schedule, scores and standings update by themselves. See [Online viewing](#online-viewing).
- **English / Italiano** interface (switch in the top-right corner).

**Use it online:** https://nkashiri.github.io/mixed-beachvolley-scheduler/

> Version 1 of this project was three Python scripts (`mixedmatches_v1.0.py`, `player_assign_v1.0.py`,
> `make_scoresheet_v1.0.py`) plus sample outputs. They have been replaced by this page and are still
> available in the git history. The scheduling algorithm in `index.html` is a direct port of that Python code.

---

## Contents

- [Quick start](#quick-start)
- [How to use it](#how-to-use-it)
  - [1. Configure](#1-configure)
  - [2. Generate](#2-generate)
  - [3. Save your tournament](#3-save-your-tournament)
  - [4. Run the tournament day](#4-run-the-tournament-day)
  - [5. Standings and heatmaps](#5-standings-and-heatmaps)
- [Online viewing](#online-viewing)
- [What the schedule guarantees](#what-the-schedule-guarantees)
- [The algorithm](#the-algorithm)
  - [Two categories (mixed pairs)](#two-categories-mixed-pairs)
  - [Extra matches for missing partnerships](#extra-matches-for-missing-partnerships)
  - [One category (open pairs)](#one-category-open-pairs)
- [Tuning parameters](#tuning-parameters)
- [Saved data format](#saved-data-format)
- [Browser support and troubleshooting](#browser-support-and-troubleshooting)
- [License](#license)

---

## Quick start

1. Open https://nkashiri.github.io/mixed-beachvolley-scheduler/, or download `index.html` and open it from your
   computer (that works offline).
2. Use **Chrome or Edge** if you want folder saving (Firefox and Safari work too, but without it — see [below](#3-save-your-tournament)).
3. Type the player names, click **🟢 Generate Optimized Schedule**.
4. Play. Enter scores as matches finish; standings update by themselves.
5. Click **⬇️ Export Data (JSON)** now and then so you never lose results.
6. Optional: switch on **🌐 Publish online** so players can follow along on their phones ([Online viewing](#online-viewing)).

---

## How to use it

### 1. Configure

| Field | What to enter |
|---|---|
| **Tournament name** | Any name. It becomes the folder / file name when you save. |
| **Tournament type** | *Two categories (mixed pairs)* — every team is one player from Category A plus one from Category B. *One category (open pairs)* — teams are formed from a single pool. |
| **Category A / Category B** | One name per line. Both lists must have the **same number of names** (at least 2 each). An odd number is fine. |
| **Players** (one-category mode) | One name per line, **at least 5**. |
| **Show config parameters** | Reveals `num_attempts` and `max_restarts` (see [Tuning parameters](#tuning-parameters)). The defaults are fine for normal tournament sizes. |
| **➕ Add missing partnerships / Play the extra phase** | Optional extra matches added *on top of* the base schedule. Explained in [Extra matches](#extra-matches-for-missing-partnerships) and [One category](#one-category-open-pairs). You can switch this on or off at any time, even mid-tournament. |

The page starts with placeholder names (`A1…A8`, `B1…B8`, `P1…P7`) so you can try it straight away.

### 2. Generate

Click **🟢 Generate Optimized Schedule**. A progress line shows the attempts being made. For up to about
14 players per category (two-category mode) or about 16 players (one-category mode) it takes a few seconds;
larger groups can take noticeably longer in the browser.

The result section shows:

- a **summary** of the schedule (number of matches, rounds, matches per player);
- **quality indicators** — green means the target was met, red means it was not (see [guarantees](#what-the-schedule-guarantees));
- the **match list**. In two-category mode it is divided into **rounds** (*Round 1*, *Round 2*, …): nobody
  plays twice in a round, and a round has at most ⌊N/2⌋ matches, one per court. The schedule usually needs a few
  more rounds than the theoretical minimum, so some rounds leave a court free (see
  [why](#why-there-are-more-rounds-than-the-minimum)). In one-category mode the list is a flat, shuffled list
  with no rounds.

Generating again gives a different (equally fair) schedule — the search is randomised.

### 3. Save your tournament

There are two ways to save, and you can use both.

**Folder autosave (Chrome / Edge).** Click **📁 Select Folder** and pick a folder on your computer. From then on
every change (generation, score, status) is saved automatically to

```
<chosen folder>/<tournament name>/tournament_data.json
```

The page remembers the folder for next time. Tournaments already in that folder appear in a drop-down, so you
can reopen one by selecting it.

> Chrome and Edge often block folder access when the file is opened by double-click (`file://`). If the
> button does nothing, use the online page (https://nkashiri.github.io/mixed-beachvolley-scheduler/), serve the
> file locally (for example `python3 -m http.server` in the repo folder, then open `http://localhost:8000`) or
> use the JSON method below.

**Export / Import JSON (every browser).** **⬇️ Export Data (JSON)** downloads the whole tournament (names,
schedule, scores, statuses, settings) as one file; **⬆️ Import Data (JSON)** loads it back exactly as it was.
This always works, even offline and from `file://`.

**Automatic browser backup (every browser).** Every change is also kept in the browser's own storage. If the
browser crashes or the tab is closed, reopening the page offers to restore the tournament you were running. This
copy lives only in that browser (and not at all in a private window), so keep a folder or JSON copy as well.

**🗑️ Reset / New Tournament** clears the page and the browser backup. It never deletes files already saved on disk.

### 4. Run the tournament day

Each match row has, from left to right:

| Element | Meaning |
|---|---|
| **#** | Match number. |
| **Team 1 vs Team 2** | The two pairs. |
| **Priority number** | Only shown for matches not yet scheduled. It adds up, for the four players, how many matches each is behind the most-active player of their category (queued "next" matches count as played). **A higher number = these players have been waiting longer** — a good pick for the next free court. |
| **Score boxes** | Enter both scores; the match is marked *Done* automatically. |
| **Four status dots** | 🟡 *Not set* · 🟢 *Next* · 🔴 *Ongoing* · ⚪ *Done*. |

Status colours also spread across the whole list: a player who is in an *ongoing* match shows **red** in every
other unfinished match, and a player queued *next* shows **green**. That makes it easy to see who is busy
before calling a match.

A practical routine: when a court frees up, pick an unset match with a high priority number whose names are
not red, set it to *Next*, then to *Ongoing* when it starts, and type the score when it ends.

If you prefer fixed rounds, start the matches under each *Round* heading together. A round with fewer matches
than courts simply leaves a court free.

### 5. Standings and heatmaps

**Individual standings** (one table per category in two-category mode) rank players by **wins**, then **point
difference**, then **points scored**. The *Played* column shows `played +next / target`, where *played* counts
done and ongoing matches.

**Validation heatmaps** show, for every pair of players, how many times something happened:

| Heatmap | Cell value |
|---|---|
| Partnerships (A × B) | times these two played **together** |
| Oppositions A vs A, B vs B | times these two played **against** each other |
| Oppositions A vs B | times an A player faced a B player across the net |

Darker = more often. When extra matches are switched on, cells changed by them are outlined in light blue.

---

## Online viewing

Players and spectators can follow a tournament on their phones while the organizer runs it on a laptop. The
laptop stays the master copy: after every change the page also sends a copy of the tournament online, and
visitors see that copy, read-only.

### For the organizer

1. Generate the schedule as usual and give the tournament a name. The name becomes part of the public link.
2. In **🌐 Publish online**, type a password (at least 6 characters) and switch on **Publish online and keep it
   updated**.
3. Share the link that appears (**📋 Copy link**), for example
   `https://nkashiri.github.io/mixed-beachvolley-scheduler/?t=beach-cup-rimini`.

From then on every change (scores, statuses, extra matches) goes online a second or two later; quick edits are
sent together. If the connection drops, the page says so and retries every 30 seconds. A phone hotspot is enough.
Keep saving to a folder or exporting JSON as usual.

- The first publish of a name claims it with your password. Anyone publishing under the same name needs the same
  password; otherwise the page asks for another name.
- The password is remembered on this device, so after a reload, or when you reopen the saved tournament,
  publishing resumes by itself.
- Switching publishing off stops the updates; visitors keep seeing the last version. **Remove online copy**
  deletes it.
- Generating a tournament under a different name never overwrites the previous tournament's online copy.

### For visitors

The link opens a view-only page: the schedule by round with colours for *not started*, *next*, *on court* and
*finished*, the scores, the standings and the heatmaps. It refreshes by itself every 20 seconds while the page
is open. The home page, https://nkashiri.github.io/mixed-beachvolley-scheduler/, lists all live tournaments.

### Several organizers

Anyone who has the password can help run the tournament from their own phone or laptop: open the tournament's
link, tap **🔑 Organizer login** and enter the password. The page switches to the organizer view with publishing
on, and from there they can do everything the organizer can.

Changes from all devices are combined. If two devices change the same match, the later change wins. Editing
devices pick up each other's changes every 15 seconds (never while someone is typing a score). Generating a new
schedule on one device replaces it on all of them.

### If the browser crashes

Nothing is lost:

- Reopen the page in the same browser: it offers to restore the tournament you were running, and publishing
  resumes by itself.
- With a folder linked (**📁 Select Folder**), every change is also on disk.
- If the device itself is gone, open the tournament's link on another device and use **🔑 Organizer login**. The
  online copy has everything up to the last couple of seconds.

### Good to know

- Online copies are deleted a week after they are first published. Your own files are never touched.
- Anyone can publish a tournament, and everything in it (tournament name, player names, scores) is public.
- The online copies are kept in a free [Supabase](https://supabase.com) database. On the free plan it is paused
  after a week without activity. While it is paused, publishing and the live page don't work (the rest of the
  page does); the owner resumes it from the Supabase dashboard before a tournament, which takes a few minutes.

### How it works

- The migrations in [`supabase/migrations/`](supabase/migrations/) create a table of tournaments, which anyone can read for 7 days,
  and the database functions `publish_tournament`, `unpublish_tournament` and `check_tournament_password`. The
  first two are the only way to write, and all three check the tournament's password, which is stored only as a
  bcrypt hash in a table no visitor can read.
- Each publish says which version of the online copy it was based on. If another device published in the
  meantime, the database refuses it (HTTP 409); the page then fetches the newer version, puts its own unsent
  changes back on top and publishes again.
- The page talks to the database's REST API directly with the project's public key; there is no server of
  its own.
- Visitors ask for changes with an "only if newer" query, so polling an unchanged tournament costs almost nothing.
- Since anyone can publish, the live view never trusts the data it receives: it keeps only names (shown as
  text), valid player numbers, numeric scores and known statuses, and recomputes the standings and heatmaps itself.

### Running your own copy

1. Create a free project at [supabase.com](https://supabase.com).
2. Create the database part: either link the repo with the [Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started)
   (`supabase login`, `supabase link --project-ref <your-ref>`, `supabase db push`), or open **SQL Editor** in the
   dashboard, paste the migration file from `supabase/migrations/` and run it.
3. Copy the project URL and its publishable key (the legacy anon key also works) into `SUPABASE_URL` and
   `SUPABASE_KEY` near the top of the app script in `index.html`. Both are meant to be public.
4. Host `index.html` anywhere, for example GitHub Pages (Settings → Pages → Deploy from a branch → `main`,
   `/ (root)`), and set `PUBLIC_PAGE_URL` to its address (used for the link when the page is opened from a file).

---

## What the schedule guarantees

### Two categories, N players per category

| Property | Value |
|---|---|
| Total matches | N(N−1)/2 |
| Matches per player | exactly N−1 |
| Each A player vs each other A player | exactly once |
| Each B player vs each other B player | exactly once |
| Each A + B partnership | at most once (every player misses exactly one possible partner) |
| A vs B cross-opposition | spread as evenly as possible (minimised worst case) |
| Rounds | nobody plays twice in a round; at most N/2 matches per round (N even) or (N−1)/2 (N odd), one per court; as few rounds as the match list allows (see table) |

| N per category | Matches | Matches per player | Courts | Rounds: theoretical minimum | Rounds: typical |
|---|---|---|---|---|---|
| 5 | 10 | 4 | 2 | 5 | 9 (occasionally 5) |
| 6 | 15 | 5 | 3 | 5 | 8–10 |
| 7 | 21 | 6 | 3 | 7 | 9–10 |
| 8 | 28 | 7 | 4 | 7 | 10–11 |
| 9 | 36 | 8 | 4 | 9 | 11–12 |
| 10 | 45 | 9 | 5 | 9 | 12 |
| 11 | 55 | 10 | 5 | 11 | 13 |
| 12 | 66 | 11 | 6 | 11 | 14 |

*Typical* is what the page produced in testing; every generated schedule is a little different.

### One category, N players

Every player plays the same number of matches, partners almost everyone exactly once, and opponents are spread
as evenly as possible. Whether *every* pair can partner exactly once depends on N mod 4 (explained
[below](#one-category-open-pairs)):

| N | N mod 4 | Base matches | Per player (base) | Pairs that never partner in base | Extra matches | Per player (base + extra) |
|---|---|---|---|---|---|---|
| 5 | 1 | 5 | 4 | none | — | — |
| 6 | 2 | 6 | 4 | 3 (a perfect matching) | 3 | 6 |
| 7 | 3 | 7 | 4 | 7 (a cycle) | 7 | 8 |
| 8 | 0 | 14 | 7 | none | — | — |
| 9 | 1 | 18 | 8 | none | — | — |
| 10 | 2 | 20 | 8 | 5 | 5 | 10 |
| 11 | 3 | 22 | 8 | 11 | 11 | 12 |
| 12 | 0 | 33 | 11 | none | — | — |

---

## The algorithm

All three generators share the same idea: **randomised greedy construction with local repair, restarted many
times, keeping the best result.** A single greedy pass is fast but can paint itself into a corner; repeating it
`num_attempts` times with different random orders and keeping the best schedule gives near-optimal results in
seconds.

### Two categories (mixed pairs)

Number the players `A0…A(N−1)` and `B0…B(N−1)`. A match is `(Aᵢ + Bₚ) vs (Aⱼ + B_q)`.

**Key observation.** If every pair of A players meets exactly once, there are N(N−1)/2 matches. Each match also
contains exactly one pair of B players on opposite sides, and there are also N(N−1)/2 pairs of B players. So the
problem becomes a matching: *assign to every A-pair a distinct B-pair, plus an orientation (which B partners
which A)*. That gives "every A meets every A once" and "every B meets every B once" for free.

**Step 1 — build the match list (`generateBestSchedule`).**

For each attempt:

1. Shuffle the list of all A-pairs `{Aᵢ, Aⱼ}`.
2. For each A-pair in that order, look at every **unused** B-pair `{Bₚ, B_q}` in both orientations
   (`Aᵢ+Bₚ vs Aⱼ+B_q` or `Aᵢ+B_q vs Aⱼ+Bₚ`). Reject options where an A player would partner a B player they
   have already partnered (**hard constraint**: no repeated partnership).
3. Score each remaining option by the cross-opposition it creates (how often each A has faced each B across the
   net):

   ```
   score = 100 × max(new worst A–B count, current global worst) + (sum of the two new counts)
   ```

   The first term keeps the **worst** A–B count as low as possible; the second breaks ties by preferring
   B players this A has faced less. Pick the lowest score.
4. **Repair.** If no option is valid (every unused B-pair would repeat a partnership), pick up to 20 earlier
   matches that involve `Aᵢ` or `Aⱼ`, in random order. For each, temporarily remove it and try to re-assign it a
   different unused B-pair/orientation such that **the stuck A-pair becomes possible again**. If one works, keep
   it and continue; otherwise undo. If no repair works, abandon this attempt.
5. When all N(N−1)/2 A-pairs are placed, compute the worst A–B cross-opposition count and how many player pairs
   reach it.

Across all attempts, keep the schedule with the **lowest worst-case cross-opposition**, breaking ties by the
**fewest pairs at that worst case**.

Since every player plays N−1 matches with N−1 different partners out of N possible, each player ends up missing
exactly one partner, and the missing partnerships form a one-to-one pairing between A and B.

**Step 2 — group into rounds (`saveReadableSchedule`).**

A round is a set of matches that can be played at the same time: nobody appears twice, so a round holds at most
⌊N/2⌋ matches, one per court. Grouping the matches is a graph-colouring problem: each match is a point, two
matches are linked when they share a player, and each round is a colour.

1. A quick greedy pass (DSATUR) gives a valid grouping, usually with a few rounds too many.
2. A tabu search (TabuCol) then tries to fit all matches into one round fewer. It keeps moving a clashing match
   to another round, picking the move that removes the most clashes and temporarily forbidding moves it has just
   undone, so it doesn't go in circles. Each success removes a round; it stops when it can't remove another, or
   at the theoretical minimum.
3. Round sizes are evened out by moving matches from fuller rounds to emptier ones where that adds no clash, and
   the fuller rounds are listed first.

`validateRounds` then checks every round again: no player twice and at most ⌊N/2⌋ matches.

#### Why there are more rounds than the minimum

The theoretical minimum is N−1 rounds (N even) or N rounds (N odd), with every court busy in every round. That
only works if, in each round, the A-pairs pair off all the A players *and* the B-pairs pair off all the B players
at the same time. Step 1 doesn't build the match list with that in mind (it balances partnerships and
oppositions instead), and an exhaustive search on schedules with up to 8 players per category showed that the
minimum is impossible for almost every list it produces. On those same lists, Step 2 found the true fewest rounds
every time (40 of 40). So the page uses the fewest rounds each list allows, in testing 2–5 more than the minimum
(see the table above), which means a free court in some rounds. If all matches take about the same time, no order
of play can finish in fewer match slots than that, even if matches start as soon as a court frees up.

**Step 3 — evaluate (`createEvaluationTables`).** Count partnership and opposition matrices for the heatmaps and
quality indicators.

### Extra matches for missing partnerships

*Two-category mode, optional (➕ checkbox).* The base schedule is never changed; extra matches are added after
it, shown in light blue.

1. Collect the missing partnerships — the A+B pairs that never played together. There are always exactly N of
   them, and each player appears in exactly one.
2. Turn them into matches by putting two missing partnerships against each other:
   - **N even:** pair them up → N/2 extra matches, **one extra match per player**.
   - **N odd:** they cannot all be paired, so a second set of N *existing* partnerships is drawn (again each
     player exactly once) and each missing partnership plays against one of those → N extra matches,
     **two extra matches per player**. This keeps everybody's total equal.
3. Every pairing choice follows, in order of importance:
   - **hard:** no opposition count (A vs A, B vs B, A vs B) may reach 3;
   - **hard:** every player gets the same number of extra matches (guaranteed by the construction);
   - **high priority:** create as many *new* A–B oppositions (0 → 1) as possible;
   - **low priority:** create as few *repeat* oppositions (1 → 2) as possible.

   This is done greedily in random order, 300 times, keeping the best set. Missing partnerships that can't be
   placed without breaking the hard rule are left out, and the page tells you how many.

### One category (open pairs)

Now there is a single pool of N players and a match is any two **disjoint** pairs `{a, b} vs {c, d}`.

**Why N mod 4 matters.** For every pair to partner exactly once, the N(N−1)/2 pairs must split into matches of
two pairs each, so N(N−1)/2 must be even. That holds only when N mod 4 is 0 or 1. Otherwise a few pairs are
held out of the base phase (the **exception set**), chosen so the rest is even and every player loses the same
number of partners:

| N mod 4 | Exception pairs | Effect on each player | Extra phase |
|---|---|---|---|
| 0 or 1 | none | partners all N−1 others once | none |
| 2 | a **perfect matching** (N/2 disjoint pairs) | misses 1 partner | the N/2 held-out pairs are arranged in a cycle and each plays the next one → N/2 matches; every held-out pair plays **twice**, as a fixed team |
| 3 | a **Hamiltonian cycle** (N pairs forming one ring through everybody) | misses 2 partners | pair *i* of the ring plays pair *i+2* (always disjoint) → N matches; every held-out pair plays **twice** |

The extra phase is fixed before the base phase is built, and its oppositions are counted from the start, so the
**whole** schedule (base + extra) is balanced. Playing only the base phase is *option A*; also playing the extra
matches is *option B*. Every player has the same number of matches in either option.

**Building the base phase (`generateBestScheduleSingle`).** For each attempt:

1. Draw a random exception set and extra phase (as above) and start the opposition counts from the extra matches.
2. While unused pairs remain:
   - take the **most constrained** pair — the one with the fewest unused pairs it could still play against
     (disjoint from it);
   - match it with the disjoint unused pair that minimises
     `100 × max(new worst opposition count, current worst) + (sum of the four new counts)`;
   - **repair** if nothing fits: look at up to 25 earlier matches, swap the stuck pair in for one of their teams,
     and put the displaced team back in the unused list (only if it can still be matched).
3. Score the attempt by the worst opposition count over the full schedule, ties broken by how many player pairs
   reach it.

Keep the best attempt. There is no round split in this mode: a single pool doesn't always split cleanly into
rounds, so matches are shown as one shuffled list. Use the status dots and priority numbers to choose what to
play next as courts free up.

---

## Tuning parameters

Shown with **Show config parameters**.

| Parameter | Default | Effect |
|---|---|---|
| `num_attempts` | 1000 | Number of full greedy constructions. More attempts = better chance of the lowest possible worst-case opposition, but longer generation time (roughly linear). Lower it (e.g. 200) for very large groups; raise it if the opposition indicators look high. |
| `max_restarts` | 500 | Two-category mode only: how hard the round grouping tries to remove rounds (search moves per attempt = max_restarts × number of matches). The default found the fewest rounds in testing and takes well under a second; even 1 still gives conflict-free rounds, sometimes one or two more of them. |

---

## Saved data format

Both folder autosave and **Export** write the same JSON. Its main fields:

| Field | Content |
|---|---|
| `tournamentMode` | `"two"` or `"one"` |
| `tournamentName` | name typed in the page |
| `menListGlobal`, `womenListGlobal` | Category A and B names (two-category mode) |
| `playersListGlobal` | player names (one-category mode) |
| `scheduleMatches` | base matches: `{id, round, m1, f1, m2, f2, scoreA, scoreB, status}` — `m1, f1` are Team 1, `m2, f2` Team 2, as indexes into the A and B name lists |
| `extraMatches` | two-category extra matches, same shape plus `isExtra` |
| `singleMatches`, `singleExtraMatches` | one-category matches: `{id, a, b, c, d, scoreA, scoreB, status}` (Team 1 = `a, b`) |
| `status` | `"neutral"`, `"next"`, `"ongoing"` or `"done"` |
| `numAttempts`, `maxRestarts`, `extraEnabled` | settings |
| `onlineEnabled`, `onlineSlug`, `onlineBase` | whether publishing online is on, the tournament's name in the public link, and the version of the online copy last seen (the password is never saved in the file) |
| `scheduleId` | random id of the generated schedule, so other organizer devices notice a new one |

It also stores the evaluation matrices so a reloaded tournament shows the same heatmaps.

---

## Browser support and troubleshooting

| Feature | Chrome / Edge | Firefox / Safari |
|---|---|---|
| Schedule, scores, standings, heatmaps | ✅ | ✅ |
| Export / Import JSON | ✅ | ✅ |
| Folder autosave | ✅ (best over `http://localhost` or `https://`) | ❌ (button hidden) |
| Publish online / live view | ✅ | ✅ |

On phones the layout fits the screen: each match shows the names on top with the score and status below, wide
tables scroll sideways inside their own box, and text fields are large enough that iPhones don't zoom in.

- **"Select Folder" does nothing** — you opened the file by double-click. Use the online page, serve it locally
  (`python3 -m http.server`) or use Export / Import.
- **"Couldn't reach the server"** when publishing, or the live page doesn't load — there's no internet, or the
  free database is paused (see [Good to know](#good-to-know)).
- **"This tournament name is already online with a different password"** — someone (maybe you, on another
  device) already published under that name. Use the same password, or change the tournament name.
- **"No valid schedule found"** — rare with small groups; click Generate again or raise `num_attempts`.
- **Generation is slow** — lower `num_attempts`. The page stays responsive while it works.
- **A red quality indicator** — generate again; each run is random, and another run often reaches the target.
- **"Round validation flagged an issue"** — shouldn't happen any more; generate again.
- **Category lists of different length** — two-category mode needs the same number of names in A and B.
  Odd groups are fine.

---

## License

[MIT](LICENSE): free to use, copy, modify and share, including commercially, as long as the copyright notice
crediting the source (this repository) is kept.
