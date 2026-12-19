# CI

## CI

`.github/workflows/quality.yml` runs the same gates as `./sfl.sh`, on every
push to `main`, on every pull request into `main`, and by hand (Actions →
Quality → Run workflow).

**The preview.** After every push to `main`, once Quality is green for that
commit, the `preview` job at the end of `quality.yml` starts the deploy of a
preview site, <https://feta.forsgren.forsgren.be> (forsgren#222). It shows what
the next release will look like on real data: the collected data of the public
metrics installation, rendered with the newest code on `main`. It never
collects, so any difference from the live metrics site comes from the code
alone, and the footer says so: the preview is built from the checkout with
`go install ./cmd/forsgren`, which records the commit in the binary, so its
footer reads "Forsgren <last release tag>+dev (c41db9e)" (forsgren#224, forsgren#237). A release is
installed as a module at a pinned commit, which records none, so it keeps the
plain version. `Scripts/build_site.sh` builds with `-buildvcs=false`, which
records neither a commit nor a release tag, so its pages read "Forsgren dev"
(forsgren#340) unless `FORSGREN_BUILD_VERSION` sets a version. A preview built
without a usable tag reads "Forsgren dev (c41db9e)" and never a stale release
number. The deploy itself lives in the preview repository,
`yveshanoulle/forsgren-metrics-feta`, whose `preview.yml` takes the pushed sha
as its one input. The job only starts it: `Scripts/dispatch_preview.sh <sha>`
POSTs a `workflow_dispatch` with the Actions secret `PREVIEW_DISPATCH_TOKEN`,
a fine-grained token that holds Actions read and write on the preview
repository and nothing else, and requires HTTP 204. Any other answer, an empty
token or a sha that is not 40 lower-case hex digits fails the run; the script
never falls back to another token or login. The job `needs:` every other job,
with no status function in its `if:`, so a commit that fails a gate never
reaches the preview; its `if:` keeps it off pull requests, where no secret
exists; it holds `contents: read` and runs on `macos-latest`; it starts
after every gate job, so it takes none of their macOS slots. Its own concurrency group never cancels a run in flight (the
shas are started in push order; of several waiting runs GitHub keeps the
newest). It is not a `workflow_run` workflow: that is a dangerous trigger.

**What runs where.** Locally, `./FBP.sh` runs `gofmt -w`, `./sfl.sh pre`,
`Scripts/build_site.sh` and `./sfl.sh post`. CI runs the same three phases
with nothing fixed: `Scripts/run_ci_phase.sh pre`, then
`Scripts/build_site.sh` into `.build/site`, then `Scripts/run_ci_phase.sh
post`. Both read `Scripts/gate_report_order.txt` with the same row rules, so
every gate runs in both, in the same order, under the same label. Before the
gates, CI checks out the commit, puts Homebrew's directories first on `PATH`
and exports `GOTOOLCHAIN` from `go.mod` (as `sfl.sh` does), sets up Node from
`.nvmrc` with `actions/setup-node` (the Node pin `sfl.sh` checks), runs
`Scripts/install_tools.sh` (as `sfl.sh` does) and `npm ci`. The runner is a
fresh machine on every run with none of the Homebrew tools the gates need,
so the installer puts them there; installing and upgrading costs nothing
lasting on a machine that is thrown away after the job. A tool still missing
after it fails the Install tools step by name.

**The self-tests run in their own workflow** (forsgren#686).
`.github/workflows/selftests.yml` (Actions → Self-tests) runs the tests of the
gates themselves after every push to `main` and by hand; `quality.yml` runs the
real gates. A self-test row is a row of `Scripts/gate_report_order.txt` whose
label ends in ` self-test` or starts with `mutation: `, and the step summary
isolation gate, which runs the self-tests that write to the step summary and so
is a self-test in full (the git sandbox isolation self-test already ends in
` self-test`). The one exception: the secret-scan self-test is secret-class (its
first case scans the real tree, forsgren#570), so it stays in Quality's main job
and in every local run, before a commit. `Scripts/ci_job_groups.txt` gives each
self-test row to a job of `selftests.yml`, and pin 8 of
`Scripts/test_gate_wiring.sh` proves that every runnable row runs in exactly one
of the two workflows, the one the rule names: nothing dropped, nothing doubled.
Self-tests gates nothing: the Release (`Scripts/release_quality.sh` reads the run
of the workflow named Quality) and the preview chain to Quality only. A red
Self-tests run on `main` opens one issue, titled after the run, through
`Scripts/open_selftests_failure_issue.sh` (the `failure_issue` job, the only one
with `issues: write`; no label, so it never counts as a failure users hit), and
only when a self-test job failed, not when jobs were cancelled or skipped. Before
the `report` job pushes the outcome and before an issue is opened,
`Scripts/selftests_superseded.sh` asks the API (`actions: read`) whether a newer
Self-tests run exists on `main`; if so nothing is pushed or opened, a
`skipped: a newer run <id> on <sha> exists; its state decides` line says so in the
log and the step summary, and a failing API call fails the job (forsgren#744). Its
`report` job renders the gate table of the self-test rows only:
`Scripts/merge_quality_report.sh view` cuts the order and group files to the
workflow's own jobs, and Quality's report does the same for its jobs, so
neither lists the other's rows as unmeasured.

A run can also be reported to a repository of the maintainer's, for a display
this public repository cannot reach: the `report_start` job sends the start and
the report job's last step the outcome, through `Scripts/dispatch_report.sh`, as
a `repository_dispatch` with the event type `forsgren-report` and five string
values (kind `selftests`, status, conclusion, tests and total). Tests is the
number of rows `Scripts/selftest_rows.sh` lists that reported a pass or a
failure, total every row it lists (`Scripts/selftests_counts.sh`, `XX` when
unreadable). The outcome also carries `checks`, the number of the run's Total
checks row. Quality reports itself the same way as kind `quality`, never on a
pull request: its `report_start` job sends the start (status `in_progress`
alone), and its report job's last step the result (status completed, the
conclusion, `cancelled` when a job was cancelled, and its checks). A run
without a checks count sends its result without checks, never a 0, and its
step is red with the named error.
Quality's checks can be split for the maintainer's dashboard: with the
repository variable `REPORT_SEND_TESTS` set to `on`, `checks` is the gate
checks alone and a further key `tests` is the Go tests count (tests plus
checks is the Total checks row); a run with no Go tests count sends no
`tests` key, its checks stay the total, and the step is red with the named
error. The variable is unset by default, and then nothing changes: `checks`
is the Total checks number and no `tests` key is sent. Order of rollout: the
receiving repository refuses unknown keys, so set the variable only after
the receiver accepts `tests` on its main.
It needs the repository secret `REPORT_TARGET_REPO`
(`owner/name`) and the secret `REPORT_DISPATCH_TOKEN`, a fine-grained token with
Contents read and write on that repository only; without either nothing is sent,
the step warns and the run stays green. Pinned by `Scripts/test_report_dispatch.sh`.

Locally, `./sfl.sh` runs what Quality runs: it skips the rows
`Scripts/selftest_rows.sh` lists (the rows of `selftests.yml`'s jobs, read from
the same two files CI runs from), counts the steps it runs without them, and
prints one line, `self-tests skipped locally (N rows): they run in the
Self-tests workflow on GitHub after the push — use --with-selftests to run them
here`, which `./FBP.sh`'s summary repeats. `./FBP.sh --with-selftests` (or
`./sfl.sh --with-selftests`, or `SFL_WITH_SELFTESTS=1`) runs every row.
`Scripts/test_sfl_selftest_skip.sh` proves the skip set is the CI self-test set.

**Which tools each macOS job installs** (forsgren#447, step 4). Every macOS
gate job passes `Scripts/install_tools.sh` a list of its own, so a job installs
only what its gates and its site build run, not the full set of
`Scripts/required_tools.txt`, which `sfl.sh` keeps installing locally. The main
`quality` job takes `Scripts/required_tools_quality_gates.txt` (gitleaks, go,
jq, languagetool, node; forsgren#591 step 2): it runs the language gate
(LanguageTool), the secret scan (gitleaks) and npm audit (jq), and no longer
installs shellcheck, yamllint, actionlint and zizmor, whose gates all run in
the `lint` job.
`quality_2` takes `Scripts/required_tools_quality_2_gates.txt` (go, node, jq);
in Self-tests, `selftest_mac_1` takes `Scripts/required_tools_selftest_mac_1_gates.txt`
(go, node, jq; the list of the old `quality_3` job) and `selftest_mac_2`
`Scripts/required_tools_selftest_mac_2_gates.txt` (the main job's five, the
environment its self-tests ran in). The Linux jobs pass their list to
`Scripts/install_tools_linux.sh`: `browser_1` (go, node), `browser_2` (node) and
`browser_3` (go, node) their own, `lint` and `selftest_linux` the four lint
tools of `Scripts/required_tools_linux.txt`, `workflows`, `isolation_1`,
`isolation_2` and `summary` `Scripts/required_tools_linux_gates.txt`. Each list
was read from the scripts of the job's rows in `Scripts/ci_job_groups.txt` and
the scripts those call. A tool a gate needs and its list lacks is not skipped:
the gate fails with `command not found`. `Scripts/test_quality_jobs.sh` pins
each job's install command, each list's content, and that no gate of a job
names a tool of the full list that the job's list lacks; a gate moved to
another job therefore needs its tools in that job's list in the same change.

**The jobs at a glance** (forsgren#686 layout). A gate not listed in
`Scripts/ci_job_groups.txt` runs in Quality's main job, so a new gate is in one
job and never in none; a new self-test row needs a row there for a job of
`selftests.yml`, or pin 8 is red. The job ids are the keys of the two
workflows. The seconds are those of the green Quality run 44116366618 of
`main`, before the split.

| Workflow | Job (name) | OS | Install tools step | Gates it runs |
|---|---|---|---|---|
| Quality | `quality` (Quality gates) | macOS | `Scripts/required_tools_quality_gates.txt` | every row no group names: the secret scan and its self-test, the language gate, the site build and the POST gates, the tail of real gates (about 220 s) |
| Quality | `quality_2` (Quality gates 2/2) | macOS | `Scripts/required_tools_quality_2_gates.txt` | Go tests and Go coverage, golden pages, the exit-trap completion behaviour, the quality-run summary (about 130 s) |
| Quality | `lint` (Lint gates) | Linux | `Scripts/required_tools_linux.txt` | actionlint, shellcheck, yamllint, zizmor, Go lint and the Go test duplication gate (about 50 s) |
| Quality | `workflows` (Workflow gates) | Linux | `Scripts/required_tools_linux_gates.txt` | the workflow pins and gate wiring, go mod tidy, sfl drives from the order file (about 380 s, the quality jobs pin 265 of it) |
| Quality | `browser_3` (Browser gates) | Linux | `Scripts/required_tools_browser_3_gates.txt` | the browser gate and the fixture-site gate, after its own site build (about 250 s) |
| Quality | `report_start` | Linux | none | the start of the run, sent by `Scripts/dispatch_report.sh` when a receiver is set (never on a pull request) |
| Quality | `report`, `preview` | Linux, macOS | none | the Quality report; the preview deploy, after every job |
| Self-tests | `selftest_mac_1` | macOS | `Scripts/required_tools_selftest_mac_1_gates.txt` | the self-tests of the old `quality_3` job and the browser gate inputs self-test (about 360 s) |
| Self-tests | `selftest_mac_2` | macOS | `Scripts/required_tools_selftest_mac_2_gates.txt` | the self-tests of the main job and the rest of `quality_2`'s (about 405 s) |
| Self-tests | `selftest_linux` | Linux | `Scripts/required_tools_linux.txt` | the self-tests of the `lint` and `workflows` jobs (about 205 s) |
| Self-tests | `isolation_1`, `isolation_2` | Linux | `Scripts/required_tools_linux_gates.txt` | the git sandbox isolation self-test, one shard each (about 540 and 215 s) |
| Self-tests | `summary` | Linux | `Scripts/required_tools_linux_gates.txt` | the step summary isolation gate (about 315 s) |
| Self-tests | `browser_1`, `browser_2` | Linux | their own lists | the browser gate self-test, one shard each, with the fixture site self-test in `browser_1` and the process self-test in `browser_2` (about 495 and 405 s) |
| Self-tests | `report`, `failure_issue` | Linux | none | the Self-tests report; the issue of a red run on `main` |
| Self-tests | `report_start` | Linux | none | the start of the run, sent by `Scripts/dispatch_report.sh` when a receiver is set |

**Why some jobs run on macOS.** The main job holds the secret scan (Homebrew's
gitleaks) and the language gate (`sandbox-exec`, LanguageTool and its Java), and
builds the site its POST gates read. `quality_2` holds the exit-trap completion
behaviour gate, which proves the idiom against bash 3.2, the bash a Mac runs
scripts with. Each self-test runs on the runner it ran on before the split, so
the self-tests of Quality's macOS jobs run in `selftest_mac_1` and
`selftest_mac_2`. A push starts 4 macOS jobs together (2 in each workflow),
under GitHub's limit of 5 macOS jobs at once for the account; `preview` starts
only after every Quality job. Quality's slowest job is now `workflows`, about
7 minutes with its setup, against 13 minutes for the whole run before the
split; the slowest self-test job, `isolation_1`, about 10 minutes.

**The tools check is derived.** `Scripts/test_quality_jobs.sh` reads the scripts
of each job's gates and the `Scripts/*.sh` those call, transitively (the
closure of `Scripts/lib_gate_select.sh`), and is red when a gate of a listed job
names a tool of `Scripts/required_tools.txt` that the job's own list lacks. A
tool needed two calls deep, such as go through `Scripts/build_fixture_site.sh`,
is therefore found. The main job's ~110 gates name the lint tools as text (a
fixture's stub in the installer self-tests, `.yamllint.yml` as a file name,
the static block self-test listing `Scripts/check_shellcheck.sh`), so its
check (`main_tools_findings`, forsgren#591 step 2) is narrower: a script a main
gate reaches, other than another job's gate script, must not run a tool its
list lacks as a command with an argument (at the start of a command, after `if`, `then`, `do`,
`!`, `$(` or `command -v`). Only `Scripts/check_*.sh` and the self-tests of the
four lint gates run those tools, and all of them are `lint` rows.

**The main job's tool install** (forsgren#591 step 2). Five green Quality runs
of `main` on 2026-10-31 (41201888104, 41206328973, 41208874000, 41211044377,
41212536251), seconds per part of the Install tools step from the log's line
times; `(i)` installed, the image lacked it, `(u)` upgraded, the image had it:

| Part | Main job | quality_2 | browser (now browser_3) | browser_1 |
|---|---|---|---|---|
| `brew update` | 16 to 36 (median 30) | 16 to 36 (26) | 18 to 34 (24) | 26 to 33 (30) |
| go (i) | 5 to 14 (13) | 6 to 16 (11) | 7 to 14 (12) | 10 to 13 (12) |
| node (u) | 0.3 to 0.7 | 0.4 to 0.8 | 0.5 to 0.9 | 0.6 to 1.3 |
| jq (u) | 0.3 to 0.7 | 0.4 to 0.7 | - | - |
| gitleaks (i) | 2 to 5 (4) | - | - | - |
| shellcheck (i) | 3 to 5 (4) | - | - | - |
| yamllint (i) | 2 to 5 (4) | - | - | - |
| actionlint (i) | 2 to 4 (3) | - | - | - |
| zizmor (i) | 2 to 5 (3) | - | - | - |
| languagetool (i) | 10 to 18 (17) | - | - | - |
| Install tools, total | 43 to 87 (82) | 23 to 50 (43) | 27 to 47 (39) | 37 to 47 (42) |
| `npm ci` (its own step) | 2 to 7 | 2 to 6 | 2 to 6 | 4 to 7 |

The Linux jobs install in 3 to 6 s (pinned builds) after 7 to 11 s of
`actions/setup-go`. So `brew update` and go cost every macOS job about the
same 40 s; what the main job adds is LanguageTool (17 s by the median, with its
own Java), gitleaks (4 s) and the four lint tools (10 to 19 s together, 14 s by
the median: 15, 13, 19, 10 and 14 s over the five runs). The four lint tools
are the part no gate of the job runs, so the main job's list leaves them out:
about 14 s off the main job's setup by the median, 10 to 19 s. The run saves
that only while the main job is the longest job.

Left as it is, with the reason:

- `brew update` (16 to 36 s in every macOS job) stays: `Scripts/install_tools.sh`
  is the estate's script, byte-identical in every repository, and the language
  gate pins LanguageTool's version and is red on another, so the job must see
  Homebrew's current formulae, not the image's snapshot.
- No `actions/cache` for a Homebrew download: none is pinned exactly. Homebrew
  installs the formula's current bottle and has no lockfile, so a cache key on
  a pin file would restore whatever was current when the cache was made.
  LanguageTool's version is pinned by the gate, not by the install.
- go (5 to 16 s in every macOS job) stays a Homebrew install: Go starts the
  `go.mod` toolchain (`GOTOOLCHAIN`), and `actions/setup-go` takes 7 to 11 s on
  the Linux jobs, so swapping it is no measurable saving.

**Measured minutes.** Longest job of three or four green Quality runs of `main`,
before the rebalance (the step 4 measurement of the layout after steps 1 to 3) and after the last
step (forsgren#447, step 8 and the runs after step 8b):

| Job | Before | After |
|---|---|---|
| Quality gates (main) | up to 10.3 | 6.0 to 7.3 |
| Quality gates 2/2 | up to 9.7 | 5.0 to 6.2 |
| Browser gates | up to 12.7 | 4.5 to 6.1 |
| Browser gates 1/2 | up to 6.7 | 4.2 to 6.0 |
| Workflow gates | up to 5.4 | 6.5 to 7.9 |

Every job is now under 8 minutes. The wall time is bounded by the macOS limit:
total macOS work divided by 5 slots.

**No further job for the main job's gates** (forsgren#277). Measured on the
ten green Quality runs of `main` from 2026-10-30 (median seconds; a job's time
is from its start to its end, the queue 2 to 3 s more):

| Job | Median s | Range s |
|---|---|---|
| Run, first job start to last job end | 489 | 474 to 595 |
| Quality gates (main) | 460 | 301 to 569 |
| Workflow gates | 432 | 328 to 475 |
| Browser gates | 353 | 294 to 450 |
| Browser gates 1/2 | 326 | 260 to 418 |
| Quality gates 2/2 | 298 | 228 to 389 |
| Summary isolation gates | 206 | 146 to 229 |
| Isolation gates 1/2 | 186 | 146 to 231 |
| Isolation gates 2/2 | 170 | 122 to 182 |
| Lint gates | 157 | 130 to 195 |
| Quality report, then preview | 8, then 10 | |

The main job is 105 s of setup (its full tool install alone 82 s, 45 to 97)
and 355 s of gates (PRE 338, POST 17). Its slowest gates, median seconds from
the log's group times: Go test duplication 67, parallel mutants library
self-test 15, private names 12, language gate self-test 11, Go coverage
self-test 10, FBP aborted run 9, private-names self-test 8,
language gate 8, data guard self-test 8, build-site self-test 8; the other 98
gates take under 8 s each. The candidates named when the issue was filed
already left the main job: the metrics and release workflow pins and the
checkout pins mutation to `workflows` (forsgren#408), the Go lint self-test to
`lint` (forsgren#447). The setup of a job, its time minus its gate steps, is 51
to 64 s on macOS (`quality_2` 51, `browser` 62, `browser_1` 64) and 30 to 32 s on
Linux.

A gate moved out of the main job shortens the run only by as much as the main
job is longer than the next longest gate job. Over the ten runs that lead was
+40, +83, +86, -54, -138, +143, -9, -144, +95 and +84 s: the main job was the
longest in 6 runs, Workflow gates or Browser gates in the other 4. So even a new
job that took every movable gate saves at most 62 s per run (the median of the
leads, a lead below 0 saving nothing; 53 s on average), less than the 65 s of
setup the rule asks it to beat. A Linux job with the three slowest Linux-run
gates (Go test duplication, parallel mutants library self-test, Go coverage
self-test, about 92 s) saves 62 s by the median and 48 s on average. The run's
floor is now Workflow gates as much as the main job.

**The main job's PRE gates in two jobs** (forsgren#672, decision #672 A). By
14 November the main job took 9 to 13 minutes again (8 to 13, average 10, over
nine runs from 10 November; its PRE step 680 s in run 43514912640), every PRE
gate one after the other. Four green Quality runs of `main` (43627000625,
43623807626, 43619206241, 43598239235), seconds per gate from the log's group
times: the main job's 105 PRE gates took 658, 596, 481 and 549 s (the sum of
the medians 578 s), Quality gates 2/2 4.7 to 6.7 minutes. The `quality_3` job
takes the eighteen of them below, picked by their measured seconds and not by
their number, so the two halves end at about the same time:

| Gate | Median s | Range s |
|---|---|---|
| privacy-posture self-test | 108 | 86 to 115 |
| browser gate (TBD tables) self-test | 57 | 53 to 62 |
| Go vulnerabilities | 13 | 10 to 15 |
| FBP aborted run | 13 | 10 to 14 |
| browser gate (default TBD fixture) self-test | 12 | 11 to 15 |
| Go coverage self-test | 12 | 7 to 13 |
| html-duplication self-test | 10 | 6 to 12 |
| bare mktemp self-test | 10 | 7 to 10 |
| markdown links | 9 | 7 to 10 |
| build-site self-test | 9 | 8 to 10 |
| FBP --no-push self-test | 8 | 5 to 8 |
| tmp failure stops self-test | 8 | 4 to 9 |
| sfl pull rebase self-test | 8 | 6 to 10 |
| FBP push-or-rebase self-test | 8 | 5 to 10 |
| workflow-triggers self-test | 7 | 7 to 8 |
| required-pages self-test | 7 | 5 to 11 |
| bare mktemp | 7 | 5 to 8 |
| npm-audit self-test | 7 | 4 to 8 |
| **quality_3, together** | **308** | 249 to 340 |
| the 87 gates left in the main job | 270 | 232 to 318 |

The main job also builds the site and runs the POST gates (about 25 s) and
installs more tools (36 to 48 s against 16 to 29 s), so both jobs come to
about 6 minutes, against 9 to 13 for the main job before. All eighteen need
only go, node and jq and name no other tool of `Scripts/required_tools.txt`
(the tools check reads names: the two dependabot merge policy gates, 45 and
31 s, name zizmor in their fixtures and so stay in the main job), read no
secret (the private names gate and the secret scan stay in the main job, with
their exit 2) and no built site, and keep their pre phase and their place in
the order file. `quality_3` has `quality_2`'s setup
on `macos-latest`, its own tools list, and hands over
`quality-report-quality_3`; the report job's `needs:`, its status and its
verdict take its result, and `preview` `needs:` it, so a red `quality_3` is a
red Quality, as any gate job. `quality_2` is named Quality gates 2/3 since. The
runners share the account's macOS slots, so the change is judged by the run's
end-to-end time over the first pushes, not by the two jobs alone. The Workflow
gates job is not split (one run near 10 minutes is not yet a recurring
bottleneck).

**Go test duplication runs in the Lint gates job** (forsgren#591). The slowest
gate left in the main job (67 s by the median above) moved to `lint`, which
took 157 s and so stays well under the main job, with no new setup: the lint
job already sets up Go and builds the `go.mod`-pinned golangci-lint for Go
lint, and the gate (`Scripts/check_test_dupl.sh`) runs that same tool through
`Scripts/lib_go_tool.sh`, with `go list`, `mktemp -d` and `grep`, nothing
macOS-only; its self-test already ran on Linux in the `workflows` job. The main
job loses 67 s. The run saves that only up to the main job's lead over the next
longest job: over the ten leads above that is 40, 67, 67, 0, 0, 67, 0, 0, 67
and 67 s, about 54 s by the median and 44 s on average. The gate runs once per
Quality run, in `lint` alone (`Scripts/ci_job_groups.txt`, pinned by
`Scripts/test_quality_jobs.sh`); `sfl.sh` and `FBP.sh` run it locally as
before, since the order file is unchanged.

**Jobs** (forsgren#259, decision #260). Quality is one workflow with parallel
jobs and one verdict: the run's conclusion is success only when every job
succeeded, and that conclusion is what the Release reads
(`Scripts/release_quality.sh` lists the runs of `quality.yml` and reads each
run's status and conclusion, never a job). The main job `quality` runs every gate that
`Scripts/ci_job_groups.txt` does not give to another job. The jobs `isolation_1`
and `isolation_2` (forsgren#426, named `Isolation gates 1/2` and `Isolation
gates 2/2`) run the git sandbox isolation self-test in two shards, one each,
with the same setup as the main job: checkout, the gate environment, Node,
the tool install and `npm ci` (on Linux since forsgren#447, below). They build
no site, since it is a PRE row. The `summary` job (forsgren#425, named `Summary isolation gates`) runs the
step summary isolation gate with the same setup: the two gates took 15 minutes
in one job (the self-test 9 min 27 s, the gate 4 min 15 s, the setup 1.5
minutes) and now run side by side, about 11 and 6 minutes; the self-test's own
9 min 27 s is then halved by the two shards, about 6 to 7 minutes per shard job
with its setup (forsgren#426); the self-tests are dealt to the shards by their seconds, heaviest first to the lighter shard (`Scripts/git_sandbox_isolation_weights.txt`, a default weight for a self-test with no row, forsgren#446), so the two shards take about the same time. The report job's status takes the results of the
isolation jobs and of the summary job too, and the `preview` job `needs:` them.

**The Lint gates job runs on Linux** (forsgren#427). The `lint` job (actionlint,
shellcheck, yamllint and zizmor with their self-tests) runs on `ubuntu-latest`,
not `macos-latest`: these tools behave the same on Linux and read files only, and
a Linux runner starts without the queue GitHub warns of for macOS arm64. Since
forsgren#447 five more jobs run on Linux (below), and since forsgren#642 the
three browser jobs; the gate jobs that stay on macOS are the ones where the
language gate needs `sandbox-exec` and the gates meet bash 3.2 and BSD tools. The job
keeps the steps of the others, but its Install tools step is
`Scripts/install_tools_linux.sh Scripts/required_tools_linux.txt` (the estate's
`Scripts/install_tools.sh` stays the Homebrew installer, unchanged), which installs the
four tools from the builds pinned in `Scripts/linux_tool_pins.txt`, no Homebrew
and no piped script. Each download's sha256 is compared with the pin before
anything is unpacked, yamllint (Python) is installed with `pip install
--require-hashes` from `Scripts/linux_yamllint_requirements.txt`, and every tool
is run and must report the pinned version (`Scripts/check_yamllint.sh` then
reuses that venv through `Scripts/lib_pinned_yamllint.sh`, which on a Mac builds
the same pinned yamllint from `Scripts/darwin_yamllint_requirements.txt`), since the image ships its own
shellcheck. The versions are the ones Homebrew installs on the Mac today
(actionlint 1.7.12, shellcheck 0.11.0, yamllint 1.38.0, zizmor 1.31.1), so a
finding on CI is the finding `./sfl.sh` shows; the checksums are actionlint's
published `checksums.txt` line and, for shellcheck and zizmor, which publish
none, the sha256 of the release file when the pin was written. Raising a pin
means changing its row there and the Homebrew formula's version in the same
change. The runner pins gate names the image of every job (the Linux jobs
below and this one on `ubuntu-latest`, every other job on `macos-latest`);
`Scripts/test_install_tools_linux.sh` runs the Linux installer on the Mac with
the download stubbed, for this job's list and for the list of the other Linux
jobs. The workflow's permissions are unchanged (`contents: read`) and no secret
is read by this job, as before.

**The Linux gate jobs** (forsgren#447, step 3). GitHub runs at most 5 macOS
jobs at once for the account, and Quality started 8 macOS gate jobs together,
so 3 waited for a slot and the run grew by up to 5 minutes. The jobs whose
gates need nothing of macOS now run on `ubuntu-latest`: `workflows`,
`summary`, `isolation_1`, `isolation_2` and `report`, with `lint` six Linux
jobs. Quality then starts 4 macOS gate jobs together (`quality`, `quality_2`,
`browser_1` and `browser`), one slot under the limit, and the `preview` job,
the fifth macOS job, starts only after every gate job (since forsgren#641 the
browser gates are three jobs, so 5 macOS gate jobs started together, at the
limit, and `preview` was the sixth; since forsgren#642 the three browser jobs
run on Linux, so 2 macOS gate jobs start together and `preview` is the
third). The runner pins gate is
red on a Linux job back on macOS, a macOS job on Linux, another image, and on
more than 5 `macos-latest` jobs with no `needs:`. What stays on macOS and why:
the main job holds the secret scan (Homebrew's gitleaks), the language gate
(`sandbox-exec`, LanguageTool and its Java) and the site build its POST gates
read; `quality_2` holds the exit-trap completion behaviour gate, which proves
the idiom against bash 3.2, the bash a Mac runs scripts with. What moved and
why it can: the `workflows`
gates read the workflows and scripts with bash, awk, sed and grep, run the
steps' scripts against stubs and build forsgren with Go, and the workflows they
pin run on `ubuntu-latest` themselves (except Quality); the git sandbox
isolation self-test (`isolation_1`, `isolation_2`) and the step summary
isolation gate (`summary`) only check that a self-test leaves a decoy
repository or a decoy step summary alone, whatever the self-test's own verdict;
the `report` job merges and renders the hand-overs with bash and awk. The four
gate jobs keep the steps of the others, but their Install tools step is
`Scripts/install_tools_linux.sh Scripts/required_tools_linux_gates.txt`, the
lint job's installer with its own list: shellcheck and yamllint, the two tools
the isolation shards' self-tests run (the shellcheck and yamllint self-tests),
from the same pinned, checksum-verified builds. Go, Node (from
`actions/setup-node`), jq and Python ship with the image; the `report` job
installs nothing. The scripts these jobs run were checked for the GNU and BSD
differences (`sed -i`, `date`, `stat`, `grep -P`, `readlink -f`, `mktemp`,
`xargs`, `find -printf`, `base64` line wrapping, `uniq -c` padding, `awk`
being mawk on Linux, `/bin/sh` being dash); the one that differed, the checkout
pins mutations' `sed -i ''`, now writes a copy with plain `sed`, the same on
both. Measured after step 3 (macOS medians in brackets): `summary` about 4 (4.7),
`isolation_1` and `isolation_2` about 4 each (4.8 and 4.5), `report` about 0.3
(0.3); the setup is shorter, the pinned install of two tools taking seconds
where Homebrew took 41 to 93. The final minutes are in the table above.

**Shards** (forsgren#426). A gate that is too long for one job runs in several,
each with a shard of its own. A row of `Scripts/ci_job_groups.txt` may carry a
third field, `<job>|<label>|<args>`, the arguments the job runs the gate with,
and the same label may stand in several jobs: `isolation_1|git sandbox
isolation self-test|--shard 1/2` and `isolation_2|git sandbox isolation
self-test|--shard 2/2`. The main job skips the gate, each shard job runs it with
its arguments, and `Scripts/run_ci_phase.sh` records its row as `<label> (shard
N/M)` (the arguments without their dashes), so a red names its shard in the
error line, the row and the details. Since `run_ci_phase v8` (forsgren#646,
decision #647 A) the arguments are canon: the field may hold only letters,
digits, `_ . / = -` and spaces, it is split into words with `read -r -a` (never
eval or an unquoted expansion), and any other character makes the row red in
its job, named, the gate not run. `Scripts/test_git_sandbox_isolation.sh`
takes `--shard N/M` and runs the self-tests at positions N, N+M, N+2M of the
sorted list of git-using self-tests (index modulo M, in the C locale): every
self-test runs in exactly one shard and a new one lands in one by itself, with
no list to edit; a bad shard (`0/2`, `3/2`, `x`) is a usage error, exit 64. The
sharding is of the whole list, before the scope picks the affected ones, so the
split does not move with the commit. Without the argument the gate runs all, as
`FBP.sh` and `sfl.sh` do: they run every order-file row once, never a shard.
`Scripts/merge_quality_report.sh merge` joins the shard rows of one gate into
the one row under the gate's own label, the one the order file declares: green
only when every shard reported green, red naming the shard that failed
(`<gate>: shard 2/2 failed`) or reported no row (`reported no row`), so a shard
job that died early never leaves the gate green. The gate's details hold the
output of every shard. Another long gate shards the same way: its rows get
`--shard` in the group file, one job each in `quality.yml`, and a test of
`--shard` in the gate's own script. `Scripts/run_ci_phase.sh <pre|post> <rows>
<details> [job]` takes the job as its fourth argument (no job, or `main`, is
the default job): a gate the group file lists runs in that job only, in the
phase the order file gives it (pre or post: `browser_3` runs its own post
gates), every other gate in the main job, so a gate is never in two jobs or
none. The group file is checked before any gate, in every job: a gate the
order file does not have, a row for the job `main`, a job name with a character
other than letters, digits, `_` and `-`, and the same job and gate twice are
each red, named. `Scripts/run_ci_phase.sh report-dir` (forsgren#574) prints the per-run folder a job keeps its
report in, `$RUNNER_TEMP/quality_<run id>_<run attempt>_<job>`: the rows
(`quality_rows.md`), the details (`quality_details/`) and the hand-over
(`handover/`). A self-hosted runner reuses its temp folder, so a fixed path let
the loop of a cancelled job write into the next run's report; with one folder
per run, attempt and job it cannot. The loop also stops on a cancel (SIGTERM or
SIGINT): it runs each gate in the background, kills the gate and everything the
gate started, writes no further row and exits 143 or 130. Each gate job hands
over its rows, details and page count, from that folder, as the artifact
`quality-report-<job>` (the names are unchanged); the `report` job
(`if: always()`, `needs:` every gate job) downloads them into its own folder,
`Scripts/merge_quality_report.sh` merges them (a gate reported by two jobs is
red, a job that handed over nothing is named and its gates read as unmeasured)
and the two renderers write the one Quality report to its run page, with the
status taken from the jobs' results. The `preview` job `needs:` all of them.
The browser gates run in three jobs (forsgren#641; two since forsgren#447,
one before). Five green Quality runs of `main` (42352015823 to 42368535167)
measured, from the log's group times: the browser gate self-test 734 to 799 s
(its first side-by-side batch 374 to 412 s, the cases of SERIAL_CASES about
41 s, the second batch with the mutation proofs 273 to 287 s, the proofs R to
Dh 55 to 62 s), the fixture-site self-test 186 to 201 s, the process self-test
67 to 105 s, the browser gate 159 to 170 s and the fixture-site gate 105 to
115 s, and the setup of a job about 70 s. `Browser gates 1/2` (the two slow
self-tests) took 959 to 1059 s and `Browser gates` (the rest) 381 to 490 s.
Now:

| Job (name) | Gates | Expected |
|---|---|---|
| `browser_1` (Browser gates 1/3) | the browser gate self-test `--shard 1/2` | about 390 s of gates, 7.7 minutes |
| `browser_2` (Browser gates 2/3) | the browser gate self-test `--shard 2/2`, the process self-test | about 475 s, 9.1 minutes |
| `browser_3` (Browser gates 3/3) | the fixture-site self-test (PRE), its own site build, the browser gate and the fixture-site gate (POST) | about 490 s, 9.3 minutes |

All the browser work, about 1350 s, plus three setups is about 8.7 minutes per
job on average, so no split of three jobs gets every job under 8 minutes; this
one keeps the three within two minutes of each other. The self-test takes
`--shard N/M` as the git sandbox isolation self-test does: its units (each
plain case and side-by-side proof, case 8 with 19 to 21 and proof B that read
its CLS, and the cases of SERIAL_CASES with their proofs as one unit) are dealt
by `Scripts/lib_isolation_shard.sh` by the seconds of
`Scripts/browser_gate_selftest_weights.txt`, so every case runs in exactly one
shard; `--list` prints what a run starts, and `Scripts/test_quality_jobs.sh`
holds the shards together to every case once. The two shards weigh 786 and 785
s of the weights file, about 393 s each on the runner's two side-by-side slots.
`browser_1` and `browser_2` build no site: their rows are PRE rows that read no
built site. `browser_3` runs its PRE row, builds its own site with
`Scripts/build_site.sh`, then runs its POST rows, all with the job name
`browser_3`; the fixture-site self-test and gate build the fixture site
themselves, hence go in its tools list. The report job's status takes the three
results, and the `preview` job `needs:` all three. The times above were
measured on macOS.

**The browser jobs run on Linux** (forsgren#642). The three browser jobs run on
`ubuntu-latest` with the Linux jobs' setup: `actions/setup-go` from `go.mod`,
the gate environment (`GOTOOLCHAIN` only, no Homebrew prefixes),
`actions/setup-node` from `.nvmrc`, then
`Scripts/install_tools_linux.sh Scripts/required_tools_browser_<n>_gates.txt`,
where node and go are setup tools (`Scripts/linux_tool_pins.txt`, kind
`setup`): nothing is downloaded, the installer runs the one the setup step put
on PATH and holds it to the version `.nvmrc` or `go.mod` pins, and then `npm ci`.
Chrome is the hosted image's: the runner-images Ubuntu readme lists "Google
Chrome" and "Chromium" under "Browsers and Drivers", and the image installs
Google Chrome from its `.deb` (`/usr/bin/google-chrome`) and links Chromium as
`/usr/bin/chromium`; `Scripts/browser_gate_chrome.mjs` tries the macOS path, then
`/usr/bin/google-chrome`, so it opens Google Chrome there with no change.
**A baseline per platform.** The browser baselines hold widths in px, and fonts
render differently on Linux than on macOS, so one file cannot hold both.
`Scripts/gate_browser.sh` and `Scripts/gate_browser_fixture.sh` pick their
default baseline with `Scripts/lib_browser_baseline.sh` by `uname -s`: Darwin
(the local FBP) reads `Scripts/browser_gate_baseline.txt` and
`Scripts/browser_gate_fixture_baseline.txt`, Linux reads
`Scripts/browser_gate_baseline_linux.txt` and
`Scripts/browser_gate_fixture_baseline_linux.txt`, and any other platform stops
the gate with exit 2, never a guess. Both follow the same rules: an exact match,
shrink-only, a reason on every row, a row only by a ruling. The Linux files hold
the widths the first Quality run on `ubuntu-latest` measured (run 42393428814,
forsgren#642 step 2): its FAIL lines named each Linux width, and the owner ruled
on the rows.
Its self-test
`Scripts/test_gate_browser_baseline.sh` runs each wrapper with `uname` and
`node` faked on PATH.
The `lint` job (forsgren#282) runs actionlint, shellcheck, yamllint and zizmor
with their self-tests, the lint rows of the order file's static block, with the
same setup and the job name `lint`, so a lint finding is its own red check on
the run. It builds no site: all are PRE rows. The order file is unchanged: the
rows keep their pre phase and their place, so `sfl.sh` and `FBP.sh` run them,
and stop after the static block, as before. The report job's status takes the
lint job's result with the others'.
The `workflows` job (forsgren#408) runs the gates that read only the workflows
and the wiring of the gates: gate wiring, the checkout pins and their
mutations, the pins of the metrics, release, starter page, vulncheck,
auto-update and preview workflows, and the quality jobs pin. It has the same
setup, builds no site (all are PRE rows) and has the job name `workflows`. They
were measured at about 260 s of the main job's PRE step, which took 11 to 14
minutes, so the main job was the critical path at 13 to 15 minutes against 8
for the next job; with them in their own job the main job is about 10 minutes.
The order file is unchanged. The report job's status takes its result too, and
the `preview` job `needs:` it.
The `quality_2` job (forsgren#447) runs nine of the main job's slower gates
and the Go coverage gate, about 180 s together since step 5: the browser gate
inputs self-test, golden pages, the git sandbox isolation
scope self-test, the exit-trap completion behaviour, the CI phase runner
self-test, Go tests, the quality-run summary, the markdown-links self-test, the
HTMLHint self-test and the html duplication generated page self-test. Go tests
and Go coverage stay together because the coverage gate reads the profile the
Go tests gate writes. It has the same setup on `macos-latest` (the exit-trap
completion behaviour gate needs bash 3.2), builds no site
(all are PRE rows and none reads `.build/site`) and has the job name
`quality_2`. The order file is unchanged: every gate keeps its row, so the jobs'
gates together are the order file's rows, each once
(`Scripts/test_quality_jobs.sh` pins that). The report job's status takes its
result too, and the `preview` job `needs:` it.
Go-only gates run on Linux (forsgren#447, steps 5 and 6). The `lint` job also
runs Go lint and its self-test (124 s on the Mac, 146 s at most; they left
`quality_2`), and the `workflows` job also runs go mod tidy, the Go test
duplication self-test and the Go vulnerabilities self-test (85 s, 106 s at
most; they left the main job; the Go vulnerabilities gate stays on macOS, in
`quality_3` since forsgren#672, and the Go test duplication gate joined `lint`
in forsgren#591, above).
Go ships with the hosted Linux image and `GOTOOLCHAIN` comes from `go.mod`, as
for the other Linux jobs, and the Go tools run from `go.mod` (`go tool`), so
neither tools list changes. `quality_2` keeps Go tests and Go coverage together
and so still needs go, node and jq. Before the move Quality gates 2/2 measured
9.3, 7.5 and 9.7 minutes and Workflow gates 4.8, 3.4 and 5.4; the results are in
the table above.

Eleven more tail gates left the main job in step 8b of forsgren#447 for the
`workflows` job (about 85 s on the Mac, 100 s at most): the release pins,
browser gate selection, Go tests, release precheck, community-files, DCO
sign-off, release plan, release report, release check and release metrics
self-tests, and the check that sfl drives from the order file. All read files
and run bash, grep, awk, sed, jq and fixture repositories (or `go test` on a
fixture module), with no BSD-only flag and no secret, so the Linux tools list
does not change. After step 8 the main job measured 9.6, 10.0, 9.1 and 9.3
minutes and Workflow gates 6.6, 6.6, 6.1 and 7.1. After step 8b the main job
measured 6.0 to 7.3 minutes and Workflow gates 6.5 to 7.9.

The three baselines steps stay in the main job: they read the built site.
`Scripts/test_quality_jobs.sh` pins the layout.

**By hand.** `quality.yml` takes no inputs when started by hand: the run is the
full Quality, as on a push. The short Quality for a release bump commit
(forsgren#230) is gone since forsgren#237: the Release workflow makes no bump
commit, it tags the Quality-green head of main.

**Check-only.** CI reports what the commit contains. gofmt runs as
`gofmt -l` (the `gofmt` row), never with `--fix`, and a gate that changes
the checked-out tree is a red row, even when it exits 0. That is how CI
treats `npm audit`: locally `Scripts/npm_audit_check.sh` may heal an
advisory with one `npm audit fix` and the new `package-lock.json` rides into
the commit; in CI the same heal is red, naming `package-lock.json`. Run
`./FBP.sh` and commit the result.

**Failures.** A failing gate does not stop its phase: every row runs, so one
run reports every failure, as `sfl.sh` does. The build runs after an
ordinary PRE red too; it is skipped after a secret-class finding (the secret
scan or the data guard), as `FBP.sh` skips it, and the POST gates are
skipped when the build did not succeed. The job's summary page lists every gate in the order
file's order, ✅, ❌ or `n/a`, with each gate's output below the table.
Gates that did not run are counted as unmeasured, never as passing.

**The run summary.** Above that table, every run page opens with the run's
key numbers (forsgren#8), written by the report job's step, which runs after a
failure or a cancel too: the status (succeeded, failed or cancelled, the
phase it stopped in, and what was red: the phase steps and the gate jobs
outside the main job, `red in: PRE, lint job`; forsgren#282), the gates passed, failed and skipped in PRE and in
POST, the Go tests passed, the total checks (every individual check that
ran, counted once: each case of every self-test and gate, each Go test, and
a gate with no case lines as one; passed and failed), the coverage total
with its floor, the floors to raise (the coverage gate's FLOORWARN count), the pages generated, the
forsgren version, the commit and trigger (push, pull request with its
number, or by hand) and the duration. `Scripts/render_quality_summary.sh`
reads them from what the run already wrote (the gate rows and outputs, the
page-count sink, `cmd/forsgren/main.go`) and from the job's status and step
outcomes, passed through `env:`. The gate jobs are the jobs of
`Scripts/ci_job_groups.txt`, in its order, each read from its
`QS_<JOB>_RESULT` (`needs.<job>.result`): a red one is named in the red list
(`red in: isolation_2 job, browser job`), a cancelled or skipped one as such
(`browser job cancelled`), never as red, and a run whose every job and phase
is green keeps its line. A number that does not exist, from a phase
that never ran or an output that is missing, shows as `—` with the reason,
never as 0. The total checks read each gate's output with one case-line
grammar, written out in the renderer: a closing verdict (`OK: …`,
`✅ test_x`, `FAIL: … contract`) is never a case; a phase that never ran
makes the total `—` naming it, never a partial sum; a gate that never
reported is named as skipped, and a gate whose case lines are in a format
the grammar does not know is named rather than counted silently. Adding a
self-test or a case raises the number. The Self-tests run's summary has its
own Total checks row, the same counter over its self-test rows
(`render_quality_summary.sh --selftests`): those rows are not split into PRE
and POST, so its total needs one row that reported, while Quality's keeps
needing both phases. `--checks` prints the number alone (passed and failed)
for the report dispatch below, and fails with a named error, never a 0, when
the total does not exist.
`--tests` prints the Go tests count alone and `--gate-checks` the Total
checks without the Go tests, so tests plus gate checks is the Total checks
row; `--tests` fails named, never a 0, when the Go tests gate reported no
test.

**From a red CI row to a local run.** A CI row carries the label sfl prints,
and the order file names the script and phase behind it:

```
grep '^gofmt|' Scripts/gate_report_order.txt   # gofmt|Scripts/check_gofmt.sh|pre|
./Scripts/check_gofmt.sh                       # that one gate
./sfl.sh pre                                   # or the whole phase
```

A POST gate reads `.build/site`, so run `./Scripts/build_site.sh` first.

**The runner.** Each job runs on a GitHub-hosted image, `macos-latest` or,
for the Linux jobs above, `ubuntu-latest`, a fresh virtual machine per run,
thrown away after it (Yves's ruling on forsgren#1, road to public: the runner
swap). The macOS image has Homebrew and a Go to start from; everything else
comes from `Scripts/install_tools.sh` (on Linux `Scripts/install_tools_linux.sh`
with the job's list), `npm ci`, the `go.mod` pins and the `.nvmrc` Node pin, as
locally.

**On pull requests, safely.** Quality triggers on `pull_request` into
`main`, so a contributor's pull request shows the same gate results as a
local `./FBP.sh` run, and never on `pull_request_target`. A pull request
from a fork runs its own code here, which is safe only because of the two
things the ruling pairs with the trigger: the machine is GitHub's and is
thrown away after the job, and a fork's `pull_request` run gets a read-only
token (`contents: read`) and no secrets. The **quality runner pins** gate
pins each job to its image (`macos-latest`, or `ubuntu-latest` for the Linux
jobs, forsgren#427 and forsgren#447),
and the rule holds for every workflow: the
**workflow triggers** gate below is red on any of them that triggers on a
pull-request event while one of its jobs runs anywhere but on a
GitHub-hosted runner. A new push to a pull request cancels its run in
flight; runs on `main` are never cancelled, each commit gets its own.

**The private-names secret.** The PRE step gets the Actions secret
`FORSGREN_PRIVATE_NAMES` through `env:`, the list the **private names**
gate searches for (see [Quality gates](quality-gates.md)). When the secret
is not set or is empty, the gate fails with exit 2 and a line that names
it: `the Actions secret FORSGREN_PRIVATE_NAMES is not set or is empty here`
(forsgren#81). A fork's pull request gets no secrets, so on one the gate is
always red; the line says so, and the maintainer runs `./FBP.sh` on the
branch instead.

**Repository settings behind the gates.** On top of that, GitHub holds
every workflow run of a pull request from an outside contributor until the
maintainer approves it, and the repository requires every action to be
pinned to a full commit SHA, the rule **checkout pins** checks in the
files. Secret scanning with push protection and Dependabot alerts are on
too, behind the secret scan and npm audit gates. These are settings, not
files: no gate can see them.

**The DCO check, on pull requests and on every push to main.**
`.github/workflows/dco.yml` triggers on `pull_request` (never
`pull_request_target`), as Quality does, and may because its one job runs
on a GitHub-hosted runner (`ubuntu-latest`), with a read-only token
(`contents: read`, `pull-requests: read`, `checks: read`), and on every push to `main`
(forsgren#81: forsgren does not work through pull requests, so until then
no commit on `main` was checked). It holds every commit of the pull
request, and every commit the push brings, to the
Developer Certificate of Origin (see [CONTRIBUTING.md](../CONTRIBUTING.md)):
`Scripts/check_dco.sh` is red on a commit with no `Signed-off-by:`
trailer, or with one whose email is not the commit author's, naming the
commit and its subject. A trailer counts only as a whole line of the
message's last paragraph, never in the body, mid-line or as the subject;
the emails are compared without case and never printed. One signer pair
counts as the same signer (forsgren#676): GitHub records a Dependabot pull
request it squash-merges as authored by
`49699333+dependabot[bot]@users.noreply.github.com`, while Dependabot signs
off as `Signed-off-by: dependabot[bot] <support@github.com>`, so that author
email with exactly that trailer line, name and email as written, passes.
That sign-off with any other author, or that author with any other
sign-off, is held to the rule; the pair is data in one place in the
script. Merge commits get no
exception. Registered automation identities are (forsgren#725; before it,
ruled 2026-10-02, any Bot account that opened the pull request): a sign-off
is a person's certificate, so the commit of a GitHub App's bot account
carries none and is exempt, named as such, which is not a certification by
that account. A commit is exempt only when its author email is the noreply
address of an identity in `.github/dco-exempt-identities.conf` (numeric
account id and login, both) and GitHub authenticated that same account as
the one that pushed to `main` (the push event's `sender`, the payload's, so
a re-run by someone else changes nothing) or, for Dependabot alone (id and
login both), as the one that opened the pull request (`pull_request.user`;
forsgren#727: another listed identity's commits in a pull request carry the
sign-off as a person's do, unless GitHub signed them for it, forsgren#728,
below), type, login and id passed through `env:`; in a
pull request the commit must also be linked to that account. Never on the
commit's author name or email alone, which anyone can write, nor on the
linked account alone, which GitHub derives from that email: a person who
pushes a commit that names a listed identity is the authenticated account,
and the commit is red, signed off or not. Red too: a bot's noreply author
that is not exempt (an unlisted bot, another account id under a listed
login), whether it signs off or not, an exempt commit that carries a
`Signed-off-by` (Dependabot's own line, the signer pair's, aside), and a
list with a line that is not `<id>|<login>[bot]`. The list is never read
from the change judged: the pull request job checks it out at the base
commit, and for a push by a Bot account `Scripts/dco_push_check.sh` reads
it through the API at `before`
(`GET /repos/{repo}/contents/.github/dco-exempt-identities.conf?ref=<before>`),
red when it cannot be read; a person's push reads no list and exempts
nothing. The check cannot see who pushed a commit into a pull request's
branch: the opener's branch takes write access to this repository.
`.github/CODEOWNERS` names the maintainer for the list, the DCO scripts and
the workflow; who may push to `main` is a repository setting.

App commit signing (forsgren#728). Since then another listed identity's
commit in a pull request it opened is exempt again, but only when GitHub
signed it for that identity. GitHub signs a commit with its `web-flow` key
when a GitHub App creates it through the API with its installation token
and no author, committer or signature of its own; a commit made in a
checkout and pushed with the same token is unsigned (the commits API says
`verification.verified: false`, reason `unsigned`). The REST
`commit.verification` object (`verified`, `reason`, `signature`,
`payload`) does not name who signed: a person's own key gives `verified:
true`, reason `valid` too, and so does every commit GitHub makes for a
person's web edit. GraphQL does: `Commit.signature { isValid state
wasSignedByGitHub signer { login databaseId } }`. On a Dependabot commit of
this repository (b0c9429e, pull request #724) it reads `isValid: true`,
`state: VALID`, `wasSignedByGitHub: true`, signer `web-flow` (id 19864447),
and `Commit.author.user` is `dependabot[bot]` (id 49699333); the REST view
of the same commit is `verified: true`, reason `valid`, committer
`web-flow`. For a GitHub signature the signer is always `web-flow`, never
the bot, so no single field names the bot: what ties the signature to it is
`wasSignedByGitHub` with the `web-flow` signer AND the author linked to the
listed account's id and login, since GitHub signs for an App only the
commits that App's token creates with its own identity. The pull request
job reads those fields with `Scripts/dco_pr_signatures.sh` (one GraphQL
call through `Scripts/lib_dco_api.sh`, paginated, the job token being
enough with `contents: read` and `pull-requests: read`) and passes them to
`Scripts/check_dco.sh` as its fifth argument. What it cannot tell apart: a
commit GitHub itself makes keeping a bot's authorship (a rebase merge on
GitHub's website) is signed the same way; its content is still the bot's
own commit.

The job never checks out the pull request's code: it reads the
commit list through the API (`gh api`, the pull request number passed
through `env:`, never as `${{ }}` inside `run:`), and checks out only
`Scripts/check_dco.sh`, its helpers and the list, at the pull request's
base commit, so a pull request cannot change the check that judges it nor
list its own author. A pull request can still
change `dco.yml` itself, which GitHub reads from the pull request: the
review of such a change is the guard there. On a push, the job checks out
the pushed commit with its history and `Scripts/dco_push_commits.sh` lists
only the pushed range, `before..after` (the two shas through `env:`),
oldest first, in the check's input lines; a push that creates a branch is
checked on its head commit, and a range with no commit in it is red, never
an empty pass. Commits of an earlier push are not judged again. A push by a
person exempts no commit, whatever author the commit names; a push by a
registered automation identity exempts that identity's own commits and no
others. A pull request merged with GitHub's merge button
lands its commits and a merge commit on `main` (forsgren#267), so
`Scripts/dco_push_check.sh` first asks the API which pull requests each
pushed commit belongs to (`GET /repos/{repo}/commits/{sha}/pulls`, `gh api`,
with the job token and the repository through `env:`). A commit of a merged
pull request of this repository whose **DCO sign-off** check run (made by
GitHub Actions) succeeded on that pull request's head is already judged by
that run, which knew who opened the pull request, so it is not judged again
and the output says so; the merge commit GitHub made for it (committed by
GitHub, verified by GitHub, its second parent that head) is exempt, and the
output says so. Every other pushed commit gets the strict rule above: a
commit of a pull request whose DCO run failed or is missing, a pull request
that is not merged or is another repository's, a squash or rebase commit
(not one of the pull request's commits), a merge commit that GitHub did not
make, verify or whose second parent is another, and every direct push. A
failed API call is asked once more after a short pause (forsgren#287:
GitHub once answered a pull request lookup with an empty body, and a
signed-off push turned red): `Scripts/lib_dco_api.sh`, which the push check
and the pull request listing (`Scripts/dco_pr_commits.sh`) share, waits
`DCO_RETRY_PAUSE` seconds (default 5) and asks again. A retry that answers
goes on with one `⚠️` line naming the first failure; a second failure is red
naming both reasons, never a pass, so an outage or a missing permission
still shows its cause. The workflow's token
reads `contents`, `pull-requests` and `checks` and writes nothing. Runs on pull requests share a group and a new push cancels the
one in flight; runs on `main` are never cancelled, each commit gets its
own. The check does not run in `sfl` or Quality, since it judges the
commits a pull request or a push brings; its
self-test does (**DCO sign-off self-test**, `Scripts/test_check_dco.sh`,
offline, with mutation proofs for the last-paragraph rule, the email
comparison, each condition of the exemption (the list, the authenticated
account, the linked account, no sign-off on an exempt commit, no pass by
signing off for a bot's author, the list read as it was before the push),
the impersonation cases among them, two for
the signer pair (without it the pair is red; widened to any bot's noreply
author, another bot's commit is green), a
throwaway repository for the push listing, and a stub `gh` for the push
check, one mutation proof per condition of its two exemptions, and one for
the retry), and **gate wiring** is red when
`dco.yml` stops running the check or the push listing, loses its push
trigger on `main`, does not check out `Scripts/lib_dco_api.sh` in both jobs,
or the self-test loses its row.

**Private names in commit messages (forsgren#213).** This repository is
public and a commit message is published with its commit. `FBP.sh` refuses a
message that names a private name, but a pull request's commits and a push
made by hand never pass through it, so the second job of `dco.yml`
(**Private names in commit messages**) judges the message of every commit a
pull request or a push to `main` brings with the same matcher and list as the
private names gate: `Scripts/check_commit_messages.sh` sends each message, on
stdin, to `Scripts/check_private_names.sh --message -` (canon v5, forsgren#733; the
job checks out `Scripts/lib_sha256.sh` beside it, which the gate sources:
the list from the Actions secrets `FORSGREN_PRIVATE_NAMES` and
`FORSGREN_PRIVATE_NAMES_EXTRA`, a case-insensitive substring match, the
repository's own name left out). A hit is red and names the short sha and the
commit's number in the list; the output never holds a name, a message or a
subject. History is never rewritten: the commit is reworded by hand, or the
name leaves the list. The job lives in `dco.yml`, not in `quality.yml`,
because that workflow already runs on every pull request and every push to
`main` without checking out the pull request's code (the check comes from the
base commit, so a pull request cannot change what judges it), has the full
history a push's range needs, and has the two commit listings:
`Scripts/dco_pr_commits.sh` (the commits API, moved out of the workflow so
both jobs list a pull request the same way) and `Scripts/dco_push_commits.sh`.
A push is listed with `--fresh`: a range `before..after` is listed as the DCO
job lists it, but a new branch (an all-zero `before`) or a `before` the
checkout does not have (a force-push removed it) cannot say which commits are
new, so every commit of the pushed head that is on no other remote branch and
no tag is listed, never the head commit alone and never nothing; a commit
another branch or a tag already holds was pushed before and is not judged
again. A list with no commit is red. In Actions the list must exist: unlike
`--message` alone, which passes without a list on a laptop, the check is
exit 2 with no secret or an emptied one, and so on a fork's pull request,
which gets no secrets. Its self-test is the **commit messages self-test**
(`Scripts/test_check_commit_messages.sh`, offline, a throwaway repository with
made-up names, mutation proofs for judging only the last commit and for
skipping the range when `before` is unavailable), and **gate wiring** is red
when `dco.yml` stops running the check, the pull request listing or the push
listing with `--fresh`.

**The metrics workflow, for installations.** `.github/workflows/metrics.yml`
is the reusable workflow a data repository calls daily (see [Running
forsgren](configuration.md#running-forsgren)). It triggers on `workflow_call` only, so it never runs in this
repository and no pull request can start it. Its one job runs on
`ubuntu-latest`, in the caller's repository and with the caller's token,
checks out the caller's repository only (never forsgren's), and asks for
`pages: write`, `id-token: write` and `contents: write` (the starter step,
the README step and the data step each push one commit) and, optionally, `pull-requests:
read` (forsgren#40), all as the caller grants them: the workflow has no
`permissions:` block, so its job takes exactly what the caller's job grants
and a caller that has not added the optional one still starts (a token
without it is a 403 the lookup of the waiting Dependabot pull request treats
as unknown). Its concurrency group is
`forsgren-publish-` and the caller's repository, `cancel-in-progress: false`
(`forsgren-metrics-` up to 1.31.4: a run GitHub never released held that
group for an installation, so a new name gives every installation a free
group; forsgren#592). It takes no inputs: the
caller's `uses: …/metrics.yml@<commit>` line is the only version. Its one
secret, `FORSGREN_TOKEN`, is optional and reaches the collect step's `env:`
only. Its
steps: set up Go (`actions/setup-go` on exactly `go.mod`'s toolchain,
`cache: false`), check its own `job.workflow_sha` is a full 40-digit commit
and its own `job.workflow_repository` one `owner/name`, then
`go install github.com/<that repository>/cmd/forsgren@<that commit>`,
check out the caller's repository (`actions/checkout`, pinned at Quality's
commit, `persist-credentials: false`), `forsgren init-config --config
forsgren.config.yml` and, when it created the file, one commit of that file
alone as `github-actions[bot]`, pushed to the branch the run is on with the token
in git's environment only (so it is in no argument, file or log and the
checkout still stores nothing), `forsgren install-readme --out README.md`
and, when it created or replaced the README, one commit of `README.md` alone,
"forsgren: update README.md", pushed the same way (an `::error` on a tag, a
branch that moved or a refused push, recorded as `readme=failed`, and the run goes on;
forsgren#110), `forsgren check-config --config
forsgren.config.yml` (its message printed between
`::stop-commands::<token>` and `::<token>::`, a fresh random token per
run, so a line of it that starts with `::` never runs as a workflow
command), `forsgren collect --config forsgren.config.yml --data
data/deployments.csv --token-expiry "${RUNNER_TEMP}/token-expiry" --cut-report
"${RUNNER_TEMP}/collect-report"` (its output shown with workflow commands stopped, its
exit status kept as a step output, and whether `FORSGREN_TOKEN` was set as the
output `token_state`), `forsgren token-probe` writing `token-probed.tsv` from
the expiry file and that state, uploaded with `actions/upload-artifact` as the
artifact `token-expiry-probe` (forsgren#276: one line, `FORSGREN_TOKEN`, a tab
and `YYYY-MM-DD`, `never` or `error: <word>`, for an installation that checks
its tokens centrally; an error line leaves the run as it is, a writer that
cannot write fails its step), a commit of
`data/` alone when it changed, pushed like the starter (an `::error` naming a
branch that moved, never a rebase or a force), `forsgren render --config
forsgren.config.yml --data data/deployments.csv` (with `--latest`,
`--waiting-pr` and `--pr-check` from the lookups), `forsgren run-summary`
appended to the job summary (with `--readme` from the README step), then `actions/upload-pages-artifact` and
`actions/deploy-pages` into the `github-pages` environment, and last two steps
that fail the job when collect failed and when the README could not be pushed
(`readme=failed`; it runs unless the run was cancelled). The job
context, not the `github` context: in a called workflow the `github`
context is the caller's. `setup-go` exports `GOTOOLCHAIN=local`, so
`go install` builds with that Go and never switches to another. The commit
and repository reach the shell through `env:`, never as `${{ }}` inside
`run:`. The two checks are regexes inside the workflow, not a script under
`Scripts/`: the job has no checkout of forsgren, and the only commit it
could fetch one at is the one still unchecked, and the starter and data
steps' logic is the commit and the push, which only git can do. The
**metrics workflow** pin below executes those very blocks, the starter,
README and data steps with a real git against a local remote.
Nothing in this repository runs the workflow, so no gate does; the pin and
actionlint, zizmor, yamllint, checkout pins and workflow triggers, which read
every workflow, are what check it.

**The starter page, forsgren.be.** The project's own page is `README.md`
rendered to one HTML page and published to GitHub Pages at
<https://forsgren.be>. `.github/workflows/starter_page.yml` builds it on a
push to `main` that touches the README, the renderer (`cmd/readmepage`,
`internal/readmepage`), the stylesheet it ships (`internal/page/styles.css`),
the build script or the workflow itself, and by hand. A published release does
not redeploy it: the page carries nothing from a release (forsgren#527). The
build job runs `Scripts/build_starter_page.sh` into
`.build/starter` (`index.html`, `styles.css`, the same stylesheet the metrics
site uses, and a `CNAME` holding `forsgren.be`) and uploads that folder; the
deploy job, the only one holding `pages: write` and `id-token: write`,
publishes it to the `github-pages` environment. The renderer reads a small
subset of Markdown and refuses everything else, naming the file and the line
(`README.md:3: unsupported Markdown, a line starting with ">": > quoted`; an
error found inside a line, such as a bad link or an image, names the first
line of its block), so a README that grows a table or a raw HTML block fails
the build instead of publishing a wrong page; every relative link in it becomes a link into the
repository on `main`. The gates that read the page (HTMLHint, the privacy
posture, and the starter-page links, which allow only this repository,
forsgren-template and the live example) are in [Quality gates](quality-gates.md).
To build it locally: `./Scripts/build_starter_page.sh`, then open
`.build/starter/index.html`.

What had to be set up once, on the repository and not in a file:

- **GitHub Pages** enabled with the source "GitHub Actions" (Settings, Pages).
  Until it is, a release-triggered run skips the deploy with a notice saying
  so, and a push or a manual run fails at the deploy step by name.
- **The `github-pages` environment** limits deployments to chosen refs: a
  branch rule for `main` and a tag rule for `v*`. Without the `v*` tag rule a
  release run builds, then is refused at the deploy job, because a release
  runs on its tag, not on `main`.
- **The custom domain** `forsgren.be`, set in Settings, Pages, only after the
  DNS is complete (the apex A and AAAA records and a `www` CNAME to GitHub
  Pages). Set earlier, GitHub's check fails and leaves the site without a
  certificate; a domain whose certificate stays empty or new is fixed by
  removing the custom domain and adding it again. HTTPS is enforced and
  `www.forsgren.be` redirects to the apex.

**No paths filter, on purpose.** The secret scan, the data guard, stray
tracked files and script references read every tracked file, so a filter
on paths would leave some change that runs no gate.

Nine PRE gates keep the CI honest:

- **gate wiring** (`Scripts/test_gate_wiring.sh`, another estate repository's,
  adapted): every runnable row of the order file has phase `pre` or `post`
  (any other phase runs in neither); `FBP.sh` and `quality.yml` each run
  PRE, the build and POST in that order; `sfl.sh` and
  `Scripts/run_ci_phase.sh` read a row with the same rules; every script
  that no row names is a declared exemption with the runner it must still
  be run by; `sfl.sh` runs the Node pin after the tool install and before
  the npm install. It holds the gate-count ratchet: `MIN_GATES`, read from
  `Scripts/gate_wiring_floor.txt` (a missing file or a value that is no
  positive whole number is red), is the floor for the rows of the order file
  (n/a rows included): below it is red, at it green, above it green with the
  warning "Raise MIN_GATES from X to Y" as a warning annotation on the run's
  summary page; it may only go up, and a self-proof shrinks the order file to
  one row under it and requires a red.
- **CI phase runner** (`Scripts/test_run_ci_phase.sh`, the estate canon
  `test_run_ci_phase v10` of `run_ci_phase v9`, whose canon home is forsgren
  since forsgren#646, decision #647 A):
  runs `Scripts/run_ci_phase.sh` over the real order file with a stub at
  every declared path (each row must run exactly once, in its own phase, in
  file order) and over made-up order files (failures, the secret-class exit,
  malformed rows, a missing or non-executable script, the tree check, a
  phase with no row), the per-run report folder (`report-dir`: one folder per
  run, attempt and job, an unset variable is exit 64), the cancel (the gate and
  its children are stopped, no row and no later gate; exit 143) and the paths in
  `quality.yml` (no fixed rows or details path; every gate job, a job that
  calls the runner's pre or post phase, read from the workflow, asks
  `report-dir` and hands its rows on through the per-run folder), group row
  arguments (the safe set, `read -r -a`, unsafe ones red and never expanded, no
  eval), the default job, post rows in a named job, the group file checks, the
  checked temp file, the build-volume TMPDIR only where the repository has
  the sites' build-volume script (forsgren has none, so it keeps the TMPDIR it
  is given and says nothing) and gate selection only where it has the sites'
  CI gate selection library (forsgren has none and its workflow sets no
  `CI_GATE_EVENT`, so every gate runs and nothing is said), and against
  weakened copies of the runner. The runner names the build-volume script
  only behind an existence test of that path, which `check_script_references
  v4` accepts as an optional script (forsgren#646).
- **quality trigger scope** (`Scripts/test_quality_trigger_scope.sh`, the
  sites' shared canon, forsgren#240): the workflow has no `paths` or
  `paths-ignore` filter, or a `paths` filter that holds every glob the gates
  read; it must have a `pull_request` trigger.
- **quality runner pins** (`Scripts/test_quality_runner_pins.sh`, forsgren's
  own, forsgren#240): the workflow runs on every push to `main` and every `pull_request` into it,
  neither with a `paths` or `paths-ignore` filter, never on
  `pull_request_target`, and on `workflow_dispatch`; and each job runs on
  the GitHub-hosted image it names, `ubuntu-latest` for the Linux jobs and
  `macos-latest` for the others (a hosted image is what makes the
  pull-request trigger safe), with at most 5 `macos-latest` jobs starting
  together (forsgren#447); since forsgren#642 the three browser jobs are Linux
  jobs too, so 2 macOS gate jobs start together.
- **workflow triggers** (`Scripts/check_workflow_triggers.sh`, forsgren's
  own): no workflow in `.github/workflows` triggers on `pull_request`,
  `pull_request_target`, `pull_request_review` or
  `pull_request_review_comment` (the two review events also run a fork's
  code) while one of its jobs may run on a self-hosted runner. A job counts
  as GitHub-hosted only when its `runs-on` is a single GitHub image label
  (`ubuntu-*`, `windows-*`, `macos-*`); the `self-hosted` label, a custom
  label, a list, a runner group, an expression such as `${{ matrix.os }}`
  and a reusable-workflow job are all judged as self-hosted, because the
  gate cannot prove otherwise. Since `check_workflow_triggers` v3
  (forsgren#645) such a job is allowed on `pull_request`, and on no other
  pull-request event, when its own job-level `if:` is an accepted guard: an
  expression false for a fork's pull request because it establishes that the
  head repository is this one, built from
  `github.event.pull_request.head.repo.full_name == github.repository` alone,
  `github.event_name != 'pull_request' ||` that comparison, or either joined
  to other conditions with `&&` (the exact grammar is in the script's
  header). A step-level `if:` or a `needs:` dependency is no guard; a
  reusable workflow is inspected when it is local and rejected when it is
  remote, unless the calling job is guarded; an inverted, weaker, misspelled
  or ambiguous expression, or a side of `||` that can be true for a fork, is
  red, naming the job. A guarded job needs no exception row. No forsgren job
  needs a guard: every one runs on a GitHub-hosted image. Red as well on a
  workflow whose `on:` it cannot read, and on a run that found no workflow
  file. It reads the YAML
  with awk, not a YAML library: PyYAML is a Python module, not a command,
  so nothing here installs it, and a parser that depends on it would stop
  gating on the first machine without it.
- **starter page workflow** (`Scripts/test_starter_page_workflow.sh`,
  forsgren's own, forsgren#132): `starter_page.yml` renders `README.md` and
  publishes it to GitHub Pages (forsgren.be). It triggers on a push to `main`
  filtered to the README, the renderer, the stylesheet, the build script and
  itself, on a published release, and by hand, never on a pull request; the
  workflow has `contents: read` and only the deploy job adds `pages: write`
  and `id-token: write`; all three jobs run on `ubuntu-latest`; every action is
  pinned at the very commit `metrics.yml` pins; the build step runs exactly
  `./Scripts/build_starter_page.sh` and uploads `.build/starter`; no `run:`
  block expands a `${{ }}` expression. A release-triggered run first asks
  `gh api repos/<repository>/pages`: a 404 skips the deploy with a notice
  naming the cause (Pages is not enabled), any other failure fails the step,
  and a push or a manual run is not checked. The check is executed in the
  test with a stub `gh`. The real file must hold every pin and each pin is
  proved by a mutant that breaks it. GitHub Pages must be enabled on the
  repository with the source "GitHub Actions" for the deploy to succeed. A
  third job, `live-check` (forsgren#205), needs `deploy`, runs only when the
  deploy step really published (the deploy job's `deployed` output) and runs
  `./Scripts/live_check.sh https://forsgren.be` with `contents: read`; the pin
  holds its needs, condition, permission, checkout and command, each proved by
  a mutant.
- **vulncheck workflow** (`Scripts/test_vulncheck_workflow.sh`, forsgren's
  own, forsgren#87): `vulncheck.yml` runs `Scripts/check_govulncheck.sh`, the
  script of the Go vulnerabilities gate, once a day (started by the estate dispatcher on the build host at 05:20 Brussels time, forsgren#616) and by hand, so a vulnerability published on a day nobody
  pushes still turns a run red; Quality runs only on a push or a pull request.
  It triggers on `workflow_dispatch` and on nothing else,
  never a schedule, a push or a pull request; it has `contents: read`, one job on
  `ubuntu-latest`, `actions/checkout` (no persisted credentials) and
  `actions/setup-go` pinned at the very commits `metrics.yml` pins, and takes
  `GOTOOLCHAIN` from `Scripts/go_toolchain.sh`; govulncheck is the version
  `go.mod` pins. The scan step sets `FORSGREN_VULN_DB_REQUIRED=1`: a
  vulnerability database it cannot reach fails the run (the gate would
  otherwise skip with a warning and exit 0, which on a schedule reads as
  green), and a found vulnerability fails it with the script's own `❌` line
  naming the IDs and the fixed version. A failed scheduled run is visible in
  Actions; no issue is opened. The real file must hold every pin and each
  pin is proved by a mutant that breaks it.
- **token expiry probe** (`Scripts/test_probe_token_expiry.sh`, forsgren's
  own, forsgren#269): `token_expiry_probe.yml` runs weekly (started by the estate dispatcher on Mondays at 05:45 Brussels time, forsgren#616) and by hand, with `contents: read` only.
  `Scripts/probe_token_expiry.sh` makes one `GET /user` call per token with
  the Actions secrets `FORSGREN_RELEASE_TOKEN`,
  `PREVIEW_DISPATCH_TOKEN` and `REPORT_DISPATCH_TOKEN` (the three the repository holds; `FORSGREN_TOKEN` lives in the installations, whose daily `metrics.yml` run uploads its own artifact of the same name and shape, forsgren#276; the token goes to curl on stdin, never in an argument or
  the output), reads `github-authentication-token-expiration` and writes
  `token-probed.tsv`, one line per secret, `<SECRET_NAME><TAB><YYYY-MM-DD |
  never | error: <reason>>`, uploaded as the artifact `token-expiry-probe`
  even when the probe fails. A header `2026-12-27 10:00:00 UTC` is the date
  `2026-12-27`; an answer with no header is `never` (GitHub sends the header
  only for a token that expires); a secret not set, a refused call (HTTP 401),
  a failed curl or an unreadable header is an `error:` line, never a skip, and
  turns the run red with a `❌` line naming the secret after the artifact is
  uploaded. The self-test uses a stub curl and pins the workflow.
- **Dependabot merge policy** (`Scripts/test_dependabot_merge_policy.sh`,
  `Scripts/test_dependabot_pr_comment.sh` and
  `Scripts/test_dependabot_merge_policy_workflow.sh`, forsgren's own,
  forsgren#664, the policy and the merge, and forsgren#666, the reusable
  workflow): `dependabot_merge.yml` starts on `workflow_run` when Quality or
  DCO completes and has one job, a call of the reusable
  `dependabot_merge_policy.yml` (the very file installations call, see
  [Dependabot merge policy](dependabot-merge.md)) with
  `settings-file: .github/dependabot-merge.conf`, the variable
  `DEPENDABOT_AUTOMERGE` as `mode` and the secret `DEPENDABOT_MERGE_TOKEN`
  passed by name. The called job runs only for a `workflow_run` of event
  `pull_request` on a `dependabot/` branch of the caller's repository (a
  fork's branch never qualifies), on `ubuntu-latest`, with
  `contents: read`, `pull-requests: write` and `actions: read` (the caller
  grants exactly those), one concurrency group per repository and branch.
  It never checks out the caller's repository: it fetches forsgren's three
  scripts (the policy, the comment and `lib_tmp.sh`) with a sparse checkout
  at its own commit (`job.workflow_sha`, checked to be 40 hex digits), without
  credentials, reads the settings file through the API from the caller's
  default branch, and runs `Scripts/dependabot_merge_policy.sh`, which reads the GitHub API
  only and is ELIGIBLE only when every condition holds: opened by
  `dependabot[bot]` from a `dependabot/<ecosystem>/` branch of this
  repository (a head repository that is another one, or deleted, blocks),
  its head still the commit the run was for; every dependency of the head commit's
  `updated-dependencies` block allowed by `.github/dependabot-merge.conf`
  (GitHub Actions patch and minor, npm development patch and minor,
  forsgren#677; an allow line may name one dependency to allow only it,
  forsgren#674; a group only if every member is; golangci-lint/v2, golang.org/x/tools and golang.org/x/vuln patch
  and minor, forsgren#738 and forsgren#741, which `dependabot.yml`'s own `golangci-lint`
  group, before `go-modules`, brings in a pull request of its own; every other Go module, the Go toolchain, Docker
  and every major stay manual), and no member matching a
  `deny` line of the settings, whatever the allow lines say (forsgren#668;
  names compared ignoring case, a pattern ending in `*` a prefix; with a
  `deny github_actions` line, every `uses:` line the pull request adds or
  removes in a workflow file is held to it too, read from the pull
  request's files, and a list not read whole, a workflow file without a
  patch or a `uses:` line it cannot read blocks; forsgren's own settings
  have no deny line, an installation denies its own forsgren reference); every workflow the config expects (Quality and DCO, the two that
  run on pull requests) completed with success for the current head commit,
  file and name both matching, the latest run deciding; open, mergeable,
  clean; not behind the default branch. Any API error or answer it cannot
  read is NOT ELIGIBLE, with the reason. The record goes to the step summary
  and to one pull-request comment that `Scripts/dependabot_pr_comment.sh`
  updates in place (a hidden marker, `github-actions[bot]`'s own comment
  only). The policy step writes `eligible=true` and `head_sha=` (the head
  commit the record names) to its outputs only after the policy exits 0.
  The repository variable `DEPENDABOT_AUTOMERGE`, the input `mode`, is the kill switch: `off`
  logs only, `on` comments "eligible: merging" or "not eligible: no merge"
  and merges, and `dry-run`, unset or any other value comments "would
  merge" or "would not merge" and merges nothing. The merge step runs only
  when the policy said eligible and the switch is exactly `on`; it is the
  one step that reads a secret, `DEPENDABOT_MERGE_TOKEN` as `GH_TOKEN`, and
  runs `gh pr merge --squash --match-head-commit` at the head commit the
  policy checked, so a pull request that moved since is refused. The token,
  not the job token, makes main's push workflows run on the merge commit;
  an empty token fails the step with a `❌` line and never falls back to
  the job token, and a refusal fails it with gh's message. The result goes
  to the step summary, and a record step (job token) adds it to the same
  pull-request comment. zizmor's `dangerous-triggers` audit flags every
  `workflow_run`, so the `workflow_run:` line carries the one inline ignore
  of that rule; the called file needs none, `workflow_call` being no
  dangerous trigger. The ignore is held to these safeguards of the called
  file: the caller's repository never checked out, only forsgren's three
  scripts at its own commit, without credentials, no artifact downloaded, no
  cache, the settings from the default branch, the one secret read in the
  merge step alone under both conditions, and the policy checking again the
  author, the head repository, the branch and the head commit. It is not
  `auto_update.yml`, the reusable workflow installations call for their own
  pin. The self-tests use a stub gh, pin the caller, the called workflow and
  the config (every workflow on `pull_request` must be expected), run the
  called workflow's commit check, settings read and merge step with a stub,
  and prove each rule with a mutant (among them: the `on` or the eligible
  condition dropped, `--match-head-commit` dropped, the job token swapped in
  or added as a fallback, the empty-token check disabled, the caller's code
  or a branch checked out, `secrets: inherit` in the caller).
  `dependabot_merge_token_check.yml`, started by hand
  only (`workflow_dispatch`, `contents: read`, `ubuntu-latest`), checks the
  Actions secret `DEPENDABOT_MERGE_TOKEN` that the merge step needs
  without printing it: set or not, its length, the `github_pat_` prefix, and
  `gh api repos/<this repository> --jq .permissions.push` with the token,
  shown as the token owner's role: for a fine-grained token that field
  answers the owner's role, not the token's own permissions (forsgren#670).
  The token needs two repository permissions, Contents: Read and write and
  Pull requests: Read and write; the check then does, read-only, the GraphQL
  read `gh pr merge` does (the newest pull request's commits), so a token
  without Pull requests access is red with a `❌` line naming Pull requests:
  Read and write and the GraphQL error. Neither write can be tested without
  writing, so the summary asks to check both in the token's settings. A
  missing token, a refused read, an owner without write access, a refused
  pull request read or no pull request to read is red. The same self-test
  pins it and runs its `run:` block against a fake gh: allowed is green,
  refused and no pull request are red, each proven with a mutant.
- **release workflow** (`Scripts/test_release_workflow.sh`, forsgren's own,
  forsgren#221): `release.yml` releases patch, minor or major in one run,
  started by hand or through the API (`workflow_dispatch` only, the input
  `bump` a choice of patch, minor, major, default patch; one release at a
  time, never cancelled). The top level has `contents: read`; the one job, on
  `ubuntu-latest`, adds exactly `contents: write`, `actions: write` and
  `issues: read`. It uses `actions/checkout` (no persisted credentials) and
  `actions/setup-go` at the commits `metrics.yml` pins, and every step is a
  tested script: Quality on main, the plan, the new version, the bump and
  `go test`, the signed-off commit, Quality dispatched on it, the release,
  the template pins, the metrics pin pull request, the report. No `run:` block
  expands a `${{ }}` expression, the tag is made only by
  `Scripts/release_publish.sh`, and the secret `FORSGREN_RELEASE_TOKEN` is in
  the env of exactly three steps. The scripts' self-tests are order-file rows.
  See [Updating and releases](updating-and-releases.md#the-release-workflow).
- **preview deploy** (`Scripts/test_dispatch_preview.sh` and
  `Scripts/test_preview_workflow.sh`, forsgren's own, forsgren#222): the
  script's self-test runs it against a stub `curl`: 204 is the only success; a
  200, 202, 302, 404, 422 or 500, or a curl that fails, fails naming the
  status; an empty token (with `GH_TOKEN` and `GITHUB_TOKEN` set or not) and a
  bad sha fail without calling curl; the token reaches curl as a header on
  stdin, never in its arguments. Three mutation proofs: a copy that accepts any
  2xx, one without the empty-token guard and one without the sha check each
  let their case pass. The workflow pin reads the `preview` job of
  `quality.yml`: its `needs:` names every other job (a gate job added later
  must be added), its `if:` is exactly the push-to-main condition and holds no
  `always()`, `failure()`, `cancelled()` or `success()`, it runs on
  `macos-latest` with `contents: read`, the fixed non-cancelling group,
  `actions/checkout` at the very commit `metrics.yml` pins without persisted
  credentials, the one secret reference of the file in the start step's
  `env:`, the exact command, no `${{ }}` in a `run:` block, nothing that
  softens a failed start, and no `workflow_run` in the file; each pin is
  proved by a mutant of the real file (a missing `needs:`, a missing
  push-only condition, `always()` added, a gate job left out of `needs:`).
- **metrics workflow** (`Scripts/test_metrics_workflow.sh`, forsgren's
  own): `metrics.yml` triggers on `workflow_call` and nothing else, and
  declares no inputs; no `run:` block expands a `${{ }}` expression; the
  step "Install forsgren from this workflow's own commit" takes
  `FORSGREN_SHA` from `${{ job.workflow_sha }}` and `FORSGREN_REPOSITORY`
  from `${{ job.workflow_repository }}`, and its `run:` block, executed
  here with a stub `go`, runs exactly
  `go install github.com/yveshanoulle/forsgren/cmd/forsgren@<commit>` for
  `yveshanoulle/forsgren`, installs `github.com/acme/forsgren` for the fork
  `acme/forsgren`, and refuses before `go` runs any commit that is not 40
  lower-case hex digits (a tag, a branch, `latest`, a short or long hash,
  capitals, surrounding spaces, a trailing `;id` or newline, empty) and any
  repository that is not one `owner/name`; `actions/setup-go` comes before
  that step and installs exactly `go.mod`'s toolchain, so a toolchain bump
  in `go.mod` without one here is red; the step "Check out the caller's
  repository" uses `actions/checkout` at the commit Quality's checkout
  uses, with `persist-credentials: false`; the step "Check the caller's
  forsgren configuration", executed with a stub `forsgren`, runs exactly
  `forsgren check-config --config forsgren.config.yml`, fails the job on a
  refusal with the message in the log and after a cross mark in the step
  summary, and leaves no line of the message that starts with `::` live as a
  workflow command, under a token that differs per run; the same step,
  executed with the real `forsgren` built from the checkout, is refused for
  a missing and an invalid `forsgren.config.yml` and passes a valid one;
  the starter step, executed with a real git against a local remote and
  with a stub and the real `forsgren`, commits a created
  `forsgren.config.yml` alone as `github-actions[bot]`, unsigned even under
  a hostile inherited git environment, pushes it to the run's branch with
  the token in git's environment only (pin 13), exits 0 for a kept file
  before any branch logic and refuses on a tag, and the workflow has no
  `permissions:` block and names no `pull-requests:` permission (pin 16: a
  called workflow that asks for more than its caller grants stops the run,
  so it takes what the caller grants);
  `workflow_call` declares the one secret `FORSGREN_TOKEN`, `required:
  false`, and the only `${{ secrets… }}` in the file is the collect step's
  `env:`; the collect step, executed with a stub and with the real
  `forsgren`, runs exactly `forsgren collect --config forsgren.config.yml
  --data data/deployments.csv --token-expiry ${RUNNER_TEMP}/token-expiry
  --cut-report ${RUNNER_TEMP}/collect-report` (the files the needs step and
  the run summary read), records its exit status as the output
  `status` and succeeds, keeps the token out of arguments, files, the log
  and outputs, with no token passes the starter and records a failure
  naming `FORSGREN_TOKEN` for a configured repository, and, as the config
  step does, leaves no line of collect's output (both streams) that starts
  with `::` live as a workflow command, under a token that differs per run,
  with the stub and with the real `forsgren`, and records `token_state`
  `set` or `missing`; the probe step (pin 37, forsgren#276), executed with
  the real `forsgren`, writes `FORSGREN_TOKEN<TAB>2027-01-12`, `never` and
  `error: missing` to `${RUNNER_TEMP}/token-probed.tsv` with exit 0, shows no
  token in its log, and fails without a token state; the upload step (pin
  38) uses `actions/upload-artifact` pinned by a full commit, names the
  artifact `token-expiry-probe`, uploads `${{ runner.temp }}/token-probed.tsv`
  with `if-no-files-found: error`, and comes after the probe step, which
  comes after collect; the data step,
  executed with a real git against a local remote, commits nothing when
  `data/` is unchanged (on a tag too), else one commit of `data/` alone as
  `github-actions[bot]`, unsigned even under a hostile inherited git
  environment, pushed to the run's branch with the token as pin 13 has it,
  refused on a tag, and failing with an `::error` naming a branch that
  moved, with no rebase and no force; the last step fails the job for any
  collect status but 0, and collect failing after storing still commits and
  pushes; the job's concurrency group is
  `forsgren-publish-${{ github.repository }}`, never the old
  `forsgren-metrics-` name, with `cancel-in-progress: false`; the render step, executed with a stub, runs
  exactly `forsgren render --out <dir> --config forsgren.config.yml --data
  data/deployments.csv`, plus `--latest <version>` when the step before it
  found one; that step, "Look up the latest forsgren release", gets the job's
  token as `GITHUB_TOKEN` (never the caller's secret), runs `forsgren
  latest-release --published "${RUNNER_TEMP}/latest-published"` (the publish
  time, for the summary's cooldown, forsgren#194), outputs a plain
  version, and outputs nothing, never failing the job, for a lookup that
  fails or an answer that is anything else; the step after it, "Look up the
  waiting Dependabot pull request", does the same for a pull request number
  (also with the job's token, and asked only when a latest release was
  found; the pull request is found by its files moving the `metrics.yml` pin
  to that release, never by its branch name, forsgren#42) and outputs its `check` (`ok`, `no-access`, `rate-limited`, `truncated`, `failed`, or `skipped`
  without a latest release) from the status file the lookup wrote, anything
  else counting as `failed`, and the render step passes `--waiting-pr
  <number>` when it is set and `--pr-check <check>` when the check is set
  (forsgren#203); the step "Write the run summary" appends
  `forsgren run-summary`'s markdown to `$GITHUB_STEP_SUMMARY` and never fails
  the run (a `run-summary` that fails appends nothing); it passes `--token-expiry
  "${RUNNER_TEMP}/token-expiry"`, the file collect writes, for the summary's
  Token line (days or hours left, the run's own token, no expiry date, an
  unreadable date, or unknown), `--collect-report
  "${RUNNER_TEMP}/collect-report"`, the report collect writes, for the
  Collected line (complete, or incomplete with the repositories the request
  budget cut short, `issues and pull requests not read`, those whose pull
  requests alone it cut short, `<repo> pull requests cut short (deployments
  and issues read)` (forsgren#320), those whose backfill of the legacy
  commits it cut short, `<repo> legacy commits cut short (deployments, issues
  and pull requests read)` (forsgren#385), and those that failed on a rate limit;
  unknown, never complete, without the file; forsgren#64), and `--latest-published
  "${RUNNER_TEMP}/latest-published"`, the file the lookup step writes, for
  the Update line's Dependabot cooldown, and `--readme <word>` only when the
  README step's `readme` output is set (forsgren#110); the step "Write the
  installation README" (pin 35), executed with the real `forsgren` and a
  real git against a local remote, runs `forsgren install-readme --out
  README.md`, outputs the word it printed as `readme`, commits a created or
  replaced `README.md` alone, "forsgren: update README.md", as
  `github-actions[bot]` (unsigned under a hostile inherited git
  environment), pushes it with the token as pin 13 has it, commits and
  pushes nothing for an unchanged README, refuses a changed one on a tag by
  name, and names a branch that moved or a refused push in an `::error`, with no
  rebase, no force and no local commit left behind; both record `readme=failed` and
  exit 0, and the data step after them still pushes `data/` alone, the run
  summary says "README: not pushed: see the README step" and the step "Fail the job
  when the README could not be pushed" (`if: ${{ !cancelled() }}`, after collect's
  own fail step) fails the job for that output only; and the whole job for the README (pin 36: the
  starter, README and summary steps run together in the workflow's order)
  gives a new installation the starter commit, the README commit and
  "README: created from forsgren X.Y.Z's", an installation with a
  hand-written README one bot commit of `README.md` alone and "replaced
  with forsgren X.Y.Z's", and its next run no commit and "README:
  unchanged";
  and install, checkout, starter, README, config
  check, collect, data commit and render come in that order, the fail step
  after publishing. Each pin is shown failing, with its own reason, on a
  mutant of the real file, judged by the pin it is aimed at.
- **quality-report render** (`Scripts/test_render_quality_report.sh`): the
  summary renderer (`Scripts/render_quality_report.sh`) keeps the declared
  order, exits 0 on a report it rendered, tells an empty or partial run from
  a clean one, and does not count an `n/a` row as a gate that should have
  reported. Its gate table (forsgren#219) is `| Gate | Checks | Result |`:
  Checks is the number of `ok:` and check-mark lines in the gate's own output,
  `not counted` (never 0) when the gate prints none and `not readable` when its
  details file cannot be read; the Gate cell is the plain label (GitHub keeps
  no in-page link or anchor in a job summary, so none is written). Under the
  table the page lists the details of the gates that are not green only (forsgren#235,
  canon `render_quality_report v3`); a green gate's full output stays in
  the job log, so a green run ends after the table. `CONTRIBUTING.md` lists every
  gate between two markers, generated by `Scripts/render_gate_list.sh` (canon
  `render_gate_list v1`, pinned by `Scripts/test_gate_wiring.sh`) from the
  order file, and the same test fails when the two differ. Shown failing, each with
  its own reason, on mutants that show 0, link a label,
  call an unreadable gate not counted and count the verdict line.
- **quality-run summary** (`Scripts/test_render_quality_summary.sh`,
  forsgren's own): the run summary (`Scripts/render_quality_summary.sh`)
  renders every number of a green run, says where a red, cancelled or
  setup-stopped run stopped, names a red gate job in its red list and a
  cancelled or skipped one as such, names a pull request's number, exits 0 on
  whatever it is given, and shows `—` with the reason for a phase that
  never ran or an output that is missing, never 0; its total checks count
  every case-line format of the real gates once, each Go test once, no
  verdict line, a red gate's failures, and name a phase they are missing, a
  gate that never reported and a case-line format they do not know; shown
  failing, each with its own reason, on mutants that write 0 instead, that
  sum only the phases they have, that count verdict lines, that drop
  the unknown-format guard, that leave a red gate job unnamed, that name a
  cancelled job as red, and that name the jobs in another order.
