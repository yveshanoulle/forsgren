# CLAUDE.md — forsgren

Guidance for Claude Code in this repository.

## What this repo is

forsgren measures the five DORA metrics for a set of GitHub repositories from
GitHub data, and publishes them as a small static page (see
[README.md](README.md)).
A new contributor starts at [docs/getting-started.md](docs/getting-started.md)
(forsgren#436), which README.md and CONTRIBUTING.md link.
It is written in Go: one module, `github.com/yveshanoulle/forsgren`.

## Layout

- `cmd/forsgren/` — the composition root; thin (`devbuild.go`, the `token-probe` and `install-readme` commands live there). Full text: [docs/agent-rules/layout-cmd-and-install.md](docs/agent-rules/layout-cmd-and-install.md).
- `internal/config/` — `Load` reads and validates an installation's `forsgren.config.yml` (format version 1, strict YAML). Also `internal/history/` (the history format v1, `data/deployments.csv`) and `internal/github/` (the small GitHub REST client `collect` reads with). Full text: [docs/agent-rules/layout-config-history-github.md](docs/agent-rules/layout-config-history-github.md).
- `internal/collect/` — `forsgren collect --config <path> --data <path> [--token-expiry <path>]` (`cmd/forsgren/collect.go`, token from `FORSGREN_TOKEN`). Full text: [docs/agent-rules/layout-collect.md](docs/agent-rules/layout-collect.md).
- `internal/metrics/` — the History page's columns (`history.go`, forsgren#68) and every metric rule. Full text: [docs/agent-rules/layout-metrics.md](docs/agent-rules/layout-metrics.md).
- `internal/page/` — the page renderer: `Data.Rows`, one table (forsgren#38), the five metrics as columns and rows; also the figures rule (alignment and thousands, forsgren#528). Full text: [docs/agent-rules/layout-page.md](docs/agent-rules/layout-page.md).
- `internal/dictionary/` (`dictionary.yml`, forsgren#370), `internal/needs/` (`needs.yml`, forsgren#73) and `cmd/readmepage/` with `internal/readmepage/` (the starter page, forsgren#132). Full text: [docs/agent-rules/layout-dictionary-needs-readmepage.md](docs/agent-rules/layout-dictionary-needs-readmepage.md).
- `Scripts/` — the gates, their self-tests and the build script; `Scripts/gate_report_order.txt` declares every gate. Also `CODE_OF_CONDUCT.md`, `README.md` (short, for visitors; its `## Configuration` stub keeps the `#configuration` anchor), `docs/` (the reference, one file per reader, [docs/quality-gates.md](docs/quality-gates.md)), `.build/` (build output, never committed) and `Scripts/check_markdown_links.sh` (every relative link in a `*.md` must resolve). Full text: [docs/agent-rules/layout-scripts-docs-and-files.md](docs/agent-rules/layout-scripts-docs-and-files.md).

## Rule files (read the file before the work)

The long per-area text of this file moved, unchanged, to one topic file each in [docs/agent-rules/](docs/agent-rules/). Read the file before the work named:

- [docs/agent-rules/layout-cmd-and-install.md](docs/agent-rules/layout-cmd-and-install.md) — before changing cmd/forsgren or install/.
- [docs/agent-rules/layout-config-history-github.md](docs/agent-rules/layout-config-history-github.md) — before changing config, the history format or the GitHub client.
- [docs/agent-rules/layout-collect.md](docs/agent-rules/layout-collect.md) — before changing collect.
- [docs/agent-rules/layout-metrics.md](docs/agent-rules/layout-metrics.md) — before changing a metric or the History columns.
- [docs/agent-rules/layout-page.md](docs/agent-rules/layout-page.md) — before changing the page renderer or how numbers are written.
- [docs/agent-rules/layout-dictionary-needs-readmepage.md](docs/agent-rules/layout-dictionary-needs-readmepage.md) — before changing the dictionary, needs.yml or the starter page.
- [docs/agent-rules/layout-scripts-docs-and-files.md](docs/agent-rules/layout-scripts-docs-and-files.md) — before adding a script, a library, a doc or a community file.
- [docs/agent-rules/ci-quality-and-preview.md](docs/agent-rules/ci-quality-and-preview.md) — before changing quality.yml or its jobs.
- [docs/agent-rules/ci-release-workflow.md](docs/agent-rules/ci-release-workflow.md) — before a release or a change to release.yml.
- [docs/agent-rules/ci-dependabot-merge.md](docs/agent-rules/ci-dependabot-merge.md) — before touching Dependabot merging.
- [docs/agent-rules/ci-other-workflows.md](docs/agent-rules/ci-other-workflows.md) — before changing one of those workflows.
- [docs/agent-rules/private-names.md](docs/agent-rules/private-names.md) — before adding a name, a path or a fixture that could name a private repository.
- [docs/agent-rules/gate-browser.md](docs/agent-rules/gate-browser.md) — before changing the browser gate or the pages it loads.
- [docs/agent-rules/gate-language.md](docs/agent-rules/gate-language.md) — before changing page text, terms or the language gate.

## Build and quality gates

- **`./FBP.sh "<message>"`** — the local run: `gofmt -w` → `./sfl.sh pre` → `./Scripts/build_site.sh` → `./sfl.sh post` → commit, and push only when everything is green. A run that ends with exit 0 without reaching its last statement (an unbound variable under bash 3.2) is reported as `Aborted ❌` and exits 1 (forsgren#136). `sfl.sh` stops a phase at its first red gate (forsgren#441): the later gates are printed `⏭ skipped` and named, FBP skips the build and POST phase, and the ordinary red still commits locally with the subject `*** RED ****` (no push); a secret-class red commits nothing. `./FBP.sh --all` and `./sfl.sh --all` run every gate. Since forsgren#686 sfl skips the self-test rows that `Scripts/selftest_rows.sh` lists (the rows of `selftests.yml`'s jobs), not counting them, and prints one `self-tests skipped locally (N rows)` line that FBP's summary repeats; `./FBP.sh --with-selftests`, `./sfl.sh --with-selftests` or `SFL_WITH_SELFTESTS=1` runs them (`Scripts/test_sfl_selftest_skip.sh`). `./FBP.sh --no-commit` runs the gates and the build only. A push refused because the remote moved is rebased over incoming commits that touch none of the local commits' files and pushed with a `⚠️` git row (CI tests that combination, not the run), at most 3 pushes; an overlap or a conflict stops red, the local commits untouched (`Scripts/fbp_push_or_rebase.sh`; forsgren#283).
- **Exit-trap completion** (forsgren#136, #137): a script under `set -e` with a top-level EXIT trap sets `COMPLETED=1` as its last statement and the trap turns an exit of 0 without it into exit 1, because bash 3.2 ends such a script with status 0 on an unbound variable; `Scripts/check_exit_trap_completion.sh` (self-test `test_check_exit_trap_completion.sh`) reads the source, `Scripts/test_exit_trap_completion_behaviour.sh` injects an abort into the real scripts. A new `set -e` script with a trap needs the idiom.
- **No producer piped into `grep -q`** (forsgren#428, found by #425): under `set -o pipefail` grep leaving at its first match can kill the producer with SIGPIPE and a present pattern reads as missing once the output passes the pipe buffer. Scripts end such a pipe in `has` (`Scripts/lib_has.sh`, sourced, reads all of stdin first); `Scripts/check_pipe_grep_q.sh` (self-test `test_check_pipe_grep_q.sh`) is red on `| grep -q` and any flag cluster with q. A script that runs in a sparse or copied checkout (the DCO push check, the fixture site build, the shellcheck gate) uses a here-string instead of the helper.
- **Temp files honour TMPDIR** (forsgren#612): on macOS a `mktemp` without a path in its template ignores TMPDIR. Scripts make temp folders and files with `tmp_dir <name>` / `tmp_file <name>` of `Scripts/lib_tmp.sh` (sourced; `lib_selftest.sh` uses it for every temp root, so a test that copies a converted script or the harness into a sandbox copies `lib_tmp.sh` beside it); where the helper is not checked out (the DCO scripts) or a canon block stays verbatim, the template is `"${TMPDIR:-/tmp}/<name>.XXXXXX"`. `Scripts/check_bare_mktemp.sh` (pre, self-tests `test_lib_tmp.sh` and `test_check_bare_mktemp.sh`) is red on any other form; `Scripts/bare_mktemp_exemptions.txt` is empty. A script without `set -e` ends each `tmp_dir`/`tmp_file` assignment with `|| { echo "❌ FAIL: <script>: cannot make a temp folder under ${TMPDIR:-/tmp}" >&2; exit 1; }` (forsgren#615; the gate is red on one that does not, `Scripts/test_tmp_failure_stops.sh` runs them).
- **Node and npm** (forsgren#2, decision #190): `.nvmrc` holds the Node major (one line, currently `26`); `sfl.sh` runs `Scripts/check_node_pin.sh` after the tool install (red with the `brew` fix when the running major differs) and `Scripts/npm_sync_install.sh` (`npm ci` when `node_modules` or its stamp `node_modules/.package-lock.sha256`, lockfile sha256 + `node<major>`, is missing or stale); the **npm lockfile sync** gate (`Scripts/check_npm_lock_sync.sh`) is red when `package.json` and `package-lock.json` disagree; CI sets Node up from `.nvmrc` with a sha-pinned `actions/setup-node`, kept by `Scripts/test_workflow_node_pin.sh`.
- **Before handing back** (forsgren#439): Writers run their tests red first, and FBP (fail fast, forsgren#441) is the check.
- **The static block** (forsgren#231, step 2) — the fast static checks (gofmt check, Go lint, actionlint, shellcheck, yamllint, zizmor) sit between `#! static-block-start` and `#! static-block-end` in `Scripts/gate_report_order.txt`, straight after the secret-class rows. The block runs to its end, then `sfl.sh` runs no later gate (each is printed `⏭ skipped`, named; the summary says `stopped after the static block`); a red gate anywhere else stops the phase the same way (`stopped after <label>`), and `FBP.sh` skips the build and the POST gates, named, and makes the RED commit. `--all` lifts the stop. CI (`run_ci_phase.sh`) does not stop: it runs every row. Pinned by `Scripts/test_sfl_static_block.sh`.
- **`./sfl.sh pre|post`** — the gates of one phase, dispatched from `Scripts/gate_report_order.txt` (`label|script|phase|class`). Before PRE, a half-merged repo (unmerged files, or a leftover `autostash` stash entry) is refused with exit 3 and named, before any pull or gate, and the recovery text warns that a conflicting `git pull --rebase --autostash` leaves both while git exits 0 (`sfl_pull_refuse_half_merged`, forsgren#603); then `git pull --ff-only`; when that cannot fast-forward, the local commits are rebased onto the upstream if the incoming commits touch none of the files of the local commits or of the staged, unstaged or untracked changes (stashed and popped with `--index`, only the stash this run made), so the gates run on the rebased tree; an overlap or a failure stops with exit 3, the files named, the local side untouched (`Scripts/sfl_pull.sh` reusing `fbp_overlap_files`; forsgren#283). Every gate is check-only here, as in CI, except npm audit's one-shot `npm audit fix` heal, whose lockfile change rides into the commit (CI turns that heal red).
- **`./Scripts/build_site.sh [out-dir]`** — builds `./cmd/forsgren` into `.build/bin/` and renders the site (default `.build/site`); writes the page count to `.build/site-page-count.log` only on full success.
- **`Scripts/fbp_agent.sh "<message>"`** — FBP.sh under an agent's own commit identity, the bot of the agent's GitHub App: author and committer come from the checkout's local git config (or `--identity "Name <email>"`), nothing is written to any git config, and a bot identity is refused unless the local credential helpers reset and name the App helper (no fallback login). `--print-identity` prints and runs nothing. Commits are not signed (an App bot has no signing key) and, for an identity of `.github/dco-exempt-identities.conf`, not signed off: `FBP.sh` leaves the `Signed-off-by` off (forsgren#725, cases 5.i to 5.m of `Scripts/test_fbp_commit_message.sh`). Cases 10 to 13 of `Scripts/test_fbp_no_push.sh` pin it.
- **`Scripts/fbp_agent_friend.sh "<message>"`** — the predecessor: FBP.sh under the agent-Friend commit identity. Kept for rollback.
- **CI** — `.github/workflows/quality.yml` runs the real gates on every push to `main`, every pull request into `main` and by hand ([docs/ci.md](docs/ci.md)); its `preview` job starts the preview deploy. Full text: [docs/agent-rules/ci-quality-and-preview.md](docs/agent-rules/ci-quality-and-preview.md).
- **`.github/workflows/release.yml`** (forsgren#221, forsgren#237) — the Release workflow: `workflow_dispatch` with `bump` and `resume`. Full text: [docs/agent-rules/ci-release-workflow.md](docs/agent-rules/ci-release-workflow.md).
- **Other workflows**: `starter_page.yml` (starter page to forsgren.be), `vulncheck.yml` (daily `Scripts/check_govulncheck.sh`), `token_expiry_probe.yml` (weekly), `dco.yml` (`Scripts/check_dco.sh`) and `metrics.yml` (the reusable workflow an installation's data repository calls). Full text: [docs/agent-rules/ci-other-workflows.md](docs/agent-rules/ci-other-workflows.md).
- **`.github/workflows/dependabot_merge.yml`** (forsgren#664) and **`dependabot_merge_policy.yml`** (forsgren#666, the reusable policy installations call) — the merge policy for Dependabot pull requests ([docs/dependabot-merge.md](docs/dependabot-merge.md)). Full text: [docs/agent-rules/ci-dependabot-merge.md](docs/agent-rules/ci-dependabot-merge.md).

Private names: this repository is public, so no tracked or untracked (not ignored) file or path may name a private repository. `Scripts/check_private_names.sh` (secret-class, PRE) enforces it. Full text: [docs/agent-rules/private-names.md](docs/agent-rules/private-names.md).

The browser gate (`Scripts/gate_browser.sh`, forsgren#205, its engine `Scripts/browser_gate.mjs`) loads the built pages in a real browser. Full text: [docs/agent-rules/gate-browser.md](docs/agent-rules/gate-browser.md).

The language gate (`Scripts/gate_language_pages.sh` running `Scripts/gate_language.sh`, forsgren#220) checks the visible text of the built site and the starter page with LanguageTool in `en-GB`. Full text: [docs/agent-rules/gate-language.md](docs/agent-rules/gate-language.md).

Adding a gate: write the script and its self-test, give each a row in the order file at its canon position, add any Homebrew tool it needs to `Scripts/required_tools.txt`, describe it in [docs/quality-gates.md](docs/quality-gates.md), and keep `Scripts/test_sfl_drives_from_order_file.sh` green (every `Scripts/test_*.sh` must be declared). [docs/development.md](docs/development.md) explains FBP.sh, sfl.sh and the order file.

## Working rules

- Conventions for TODO/SHIPPED and issues: [CONVENTIONS.md](CONVENTIONS.md).
- The plan and Yves's rulings for the bootstrap are on [#1](https://github.com/yveshanoulle/forsgren/issues/1).
- Configuration errors never prevent metrics from being generated and never stay invisible to maintainers (forsgren#538): a refused setting falls back to its default, and the settings page, the log and the setup issue all say so.
- Tests first: a new behaviour starts with a test seen failing; a ported gate comes with its fixtures, seen green, plus one mutation seen red.
- Exceptions need Yves's yes, recorded on an issue (#1): a suppression, an exclusion, or an entry in `Scripts/npm_audit_exceptions.txt` (#13, re-checked weekly).
- Test fixtures use made-up repositories (`acme/app`), never real private ones; the page shows numbers and dates only.

## Code Health (CodeScene MCP), for every Go change

Adopted from another estate repository by Yves on 2026-10-02. An in-session check, deliberately not an sfl or CI gate.

- **Before the FBP of a Go change**, review the changed files with the CodeScene MCP (`code_health_review`, or `analyze_change_set` for several). Report each changed file's score in the hand-off.
- **Floor 9.0:** every Go file stays at 9.0 or above. Warn the moment a change would drop a file below it, and fix it before the FBP.
- **Scoreboard and ratchet:** [codescene-scores.json](codescene-scores.json) holds a row per Go file. `minScore` is the score minus 0.1 for a file below 10 (never below 9.0), and exactly 10.0 for a file at 10.0. Never drop a file below its `minScore`; lift it when a score improves. Update the rows of every reviewed file at each hand-off, and add a row for every new Go file.
- **Rules:** [.codescene/code-health-rules.json](.codescene/code-health-rules.json) puts the cyclomatic-complexity warning at 7 for all Go code, tests included, mirroring `.golangci.yml`'s gocyclo (min-complexity 6, tests included). Change both together.
- **On a Mac without the CodeScene MCP**, say so in the hand-off instead of a score. Never report a score from memory.
