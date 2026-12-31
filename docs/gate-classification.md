# Gate classification

Every check this repository runs, and the class each one has. It was written
with forsgren#216, the step after the quality gates moved to the shared canon
versions (forsgren#215) and the local build got `--no-push` and fix mode
(forsgren#214).

A gate is not "present" or "absent". It is one of three classes:

- **required**: it runs here, in sfl and in CI. Its canon id and version are
  on its `# canon:` line, when the script has one.
- **n/a**: it does not apply to this repository, and the reason is written
  down in the order file.
- **documented exception**: the gate runs, but one finding or one rule is
  excused. The excuse is a row in a data file with a required reason, or a
  rule written in the gate and its documentation.

A gap is closed when a test shows the behaviour. A matching version line does
not close it.

## The order file, row by row

[Scripts/gate_report_order.txt](../Scripts/gate_report_order.txt) is the one
list sfl and CI both run. It has 167 rows: 163 with a script and 4 `n/a`
rows. All scripts are in `Scripts/`. The phase is `pre` (repository inputs and
checker behaviour) or `post` (the generated site). `secret-class` means a
finding blocks the commit as well as the push. A row for a self-test is
named after the gate it proves; sourced helpers are not rows, only their
self-tests are. The rows between the `#! static-block-start` and
`#! static-block-end` marker lines (gofmt, Go lint, actionlint, shellcheck,
yamllint, zizmor, each after its self-test) are the static block: when one is red, sfl and FBP skip every
later gate, named; CI runs them all (see [development.md](development.md)).

| # | Label | Script | Phase | Class |
|---|-------|--------|-------|-------|
| 1 | secret-scan self-test | `test_check_secrets.sh` | pre, secret-class | required, `test_check_secrets v1` |
| 2 | secret scan | `check_secrets.sh` | pre, secret-class | required, `check_secrets v1` |
| 3 | data guard self-test | `test_check_data_guard.sh` | pre | required |
| 4 | data guard | `check_data_guard.sh` | pre, secret-class | required |
| 5 | private-names self-test | `test_check_private_names.sh` | pre | required |
| 6 | private names | `check_private_names.sh` | pre, secret-class | required |
| 7 | gofmt self-test | `test_check_gofmt.sh` | pre | required |
| 8 | gofmt | `check_gofmt.sh` | pre | required |
| 9 | Go lint self-test | `test_check_go_lint.sh` | pre | required |
| 10 | Go lint | `check_go_lint.sh` | pre | required |
| 11 | actionlint self-test | `test_check_actionlint.sh` | pre | required, `test_check_actionlint v1` |
| 12 | actionlint forsgren cases self-test | `test_check_actionlint_forsgren.sh` | pre | required |
| 13 | actionlint | `check_actionlint.sh` | pre | required, `check_actionlint v1` |
| 14 | shellcheck self-test | `test_check_shellcheck.sh` | pre | required |
| 15 | shellcheck | `check_shellcheck.sh` | pre | required |
| 15a | pinned yamllint self-test | `test_lib_pinned_yamllint.sh` | pre | required; `lib_pinned_yamllint.sh` finds or builds yamllint from the hashed lock (`darwin_yamllint_requirements.txt`; on Linux the CI venv of `linux_yamllint_requirements.txt`), never Homebrew; fixture wheel, no network; the macOS lock serves Apple Silicon and Intel (both PyYAML macOS wheels hashed); 7 mutation proofs |
| 16 | yamllint self-test | `test_check_yamllint.sh` | pre | required |
| 17 | yamllint | `check_yamllint.sh` | pre | required |
| 18 | zizmor self-test | `test_check_zizmor.sh` | pre | required |
| 19 | zizmor | `check_zizmor.sh` | pre | required |
| 20 | private-names secret sync self-test | `test_sync_private_names_secrets.sh` | pre | required |
| 21 | private-names local file self-test | `test_ensure_private_names_file.sh` | pre | required |
| 22 | sfl pull contract | `test_sfl_pull.sh` | pre | required, `test_sfl_pull v5` (each mutant sits in its own folder beside a copy of `fbp_push_or_rebase.sh`, which `sfl_pull v2` sources) |
| 160 | sfl pull rebase self-test | `test_sfl_pull_rebase.sh` | pre | required; ported from the estate canon (`test_sfl_pull_rebase v1`) on `lib_selftest.sh`: `sfl_pull.sh` (`sfl_pull v2`) in a temp bare remote and two clones: an unrelated incoming commit rebased with the staged change still staged, the unstaged one kept and no stash left; an incoming commit on the staged file or on the local commit's file stopped with exit 3, the file named, the local side untouched; 2 mutation proofs, each asserting the reason (forsgren#283, step 2 of 2); a half-merged repo (unmerged files, a leftover autostash entry, both) refused with exit 3 before any pull, a clean tree with an ordinary stash still pulled, 2 more mutation proofs (forsgren#603, an estate fix) |
| 23 | npm manifest policy self-test | `test_check_guardrail_packages.sh` | pre | required, `test_check_guardrail_packages v1` |
| 24 | npm manifest policy | `check_guardrail_packages.sh` | pre | required, `check_guardrail_packages v2` |
| 25 | tool install self-test | `test_install_tools.sh` | pre | required, `test_install_tools v1` |
| 161 | Linux tool install self-test | `test_install_tools_linux.sh` | pre | required; forsgren's own (forsgren#427, not canon): `install_tools_linux.sh`, the Linux installer the Lint gates job calls on ubuntu-latest, with the download and Python stubbed: four pinned tools installed and run at their pinned version, a wrong sha256 refused with nothing installed, another version, a tool with no pin, an empty list, another CPU and an unhashed requirements file red, the real pin list checked, 2 mutations |
| 26 | npm install sync self-test | `test_npm_sync_install.sh` | pre | required, `test_npm_sync_install v1` |
| 27 | site-settings self-test | `test_lib_site_settings.sh` | pre | required, `test_lib_site_settings v3` |
| 28 | HTMLHint self-test | `test_gate_htmlhint.sh` | pre | required, `test_gate_htmlhint v4` |
| 29 | HTMLHint | `gate_htmlhint.sh` | post | required, `gate_htmlhint v2` |
| 30 | Stylelint self-test | `test_gate_stylelint.sh` | pre | required, `test_gate_stylelint v2` |
| 31 | Stylelint | `gate_stylelint.sh` | post | required, `gate_stylelint v2` |
| 32 | Stylelint source-fix self-test | `test_fix_source_css.sh` | pre | required |
| 33 | starter page build | `build_starter_page.sh` | post | required |
| 34 | starter page HTMLHint | `gate_htmlhint_starter.sh` | post | required |
| 35 | starter page privacy posture | `check_privacy_posture_starter.sh` | post | required |
| 36 | starter page links | `check_starter_links.sh` | post | required |
| 37 | language gate self-test | `test_gate_language.sh` | pre | required, `test_gate_language v3`; LanguageTool stubbed, 11 mutations |
| 38 | language pages wrapper self-test | `test_gate_language_pages.sh` | pre | required; the wrapper's own, the canon gate stubbed, 4 mutations |
| 39 | language gate | `gate_language_pages.sh` | post | required; runs `gate_language.sh` (`gate_language v3`) over the metrics site and the starter page; LanguageTool 6.8 run locally and offline; mode `enforce` in `language_settings.txt`; the dictionary is passed as the terms file (`--terms`, forsgren#369); the allowlist and the baseline are data files (see below) |
| 40 | baseline report self-test | `test_report_baselines.sh` | pre | required, `test_report_baselines v5`; the report itself, `report_baselines.sh` (`report_baselines v6`, sideways rows since forsgren#350, keyboard rows since forsgren#747), is presentation, not a gate: Quality calls it in three steps (see below) |
| 41 | deployed-pages self-test | n/a | n/a | n/a: forsgren does not deploy its generated pages from this repository, so there is no deployed-pages verification to self-test |
| 42 | required-pages self-test | `test_validate_required_pages.sh` | pre | required, `test_validate_required_pages v1` |
| 43 | required-pages manifest | `validate_required_pages.sh` | post | required, `validate_required_pages v1` |
| 44 | publish-release shape | n/a | n/a | n/a: forsgren has no publish-release script: a release is a git tag made by the maintainer |
| 45 | mutation: checkout pins | `test_workflow_checkout_pins_mutations.sh` | pre | required, `test_workflow_checkout_pins_mutations v2` |
| 46 | checkout pins | `test_workflow_checkout_pins.sh` | pre | required, `test_workflow_checkout_pins v1` |
| 47 | html-duplication self-test | `test_check_html_dupl.sh` | pre | required, `test_check_html_dupl v10` |
| 48 | html duplication | `check_html_dupl.sh` | pre | required, `check_html_dupl v8` |
| 49 | html duplication, generated page self-test | `test_check_html_dupl_site.sh` | pre | required |
| 50 | html duplication, generated page | `check_html_dupl_site.sh` | post | required |
| 51 | golden-pages self-test | `test_check_golden_pages.sh` | pre | required |
| 52 | golden pages | `check_golden_pages.sh` | pre | required |
| 53 | FBP --no-push self-test | `test_fbp_no_push.sh` | pre | required, `test_fbp_no_push v6` (v6: cases 10 to 13 pin `fbp_agent.sh`, the agent's own identity from the local git config and no fallback login) |
| 159 | FBP push-or-rebase self-test | `test_fbp_push_or_rebase.sh` | pre | required; ported from the estate canon (`test_fbp_push_or_rebase v2`), forsgren's form: a copy of the real `FBP.sh` with `fbp_push_or_rebase.sh` (`fbp_push_or_rebase v3`) in a throwaway repository whose bare origin moves during the run: unrelated incoming file rebased, signed off and pushed with the ⚠️ row, same file stopped with the local commit untouched, nothing incoming, another refusal, moved again, moved every time (3 pushes); 1 mutation proof (forsgren#283, step 1 of 2) |
| 159a | temp helper self-test | `test_lib_tmp.sh` | pre | required, `test_lib_tmp v2`; ported from the estate canon (forsgren#612): `tmp_dir` and `tmp_file` of `lib_tmp.sh` (`lib_tmp v2`) make `<name>.XXXXXX` directly in TMPDIR, one slash after a TMPDIR that ends in one, and refuse an empty name or a slash (exit 2); 3 mutation proofs (the TMPDIR prefix dropped lands in the macOS per-user folder, the slash refusal dropped escapes TMPDIR, the trailing slash kept doubles it). Proof A needs macOS, so the row stays in the main job |
| 159b | bare mktemp self-test | `test_check_bare_mktemp.sh` | pre | required, `test_check_bare_mktemp v2`; ported from the estate canon (forsgren#612): synthetic repositories for every bare form (no template, `-d`, `-t`, `-p`, a template without a path), a workflow, an extension-less script, an untracked file, two calls on one line, the templated forms and the helper green, an ignored file green, an empty tree red, the exemption list fail closed, and this repository green; 6 mutation proofs |
| 159c | bare mktemp | `check_bare_mktemp.sh` | pre | required, `check_bare_mktemp v2` plus forsgren#615's rule (an unchecked `tmp_dir`/`tmp_file` assignment in a script without `set -e` is red); red on a `mktemp` whose template has no path in every shell script and workflow `repo_files` lists, since macOS then ignores TMPDIR; documented exception: `Scripts/bare_mktemp_exemptions.txt`, `<path>\|<reason>`, empty |
| 159d | tmp failure stops self-test | `test_tmp_failure_stops.sh` | pre | required, `test_tmp_failure_stops v1` (forsgren#615): each script without `set -e` that makes a temp folder or file (14, `sfl.sh` and `run_ci_phase.sh` in throwaway repositories) is run with TMPDIR at a path that cannot hold a folder and must stop with a `❌ FAIL: <script>: cannot make a temp ...` line naming it, write nothing outside the temp folder, and leave no entry in `/`; a mutation proof (the check removed from one script is red) |
| 159e | local hook self-test | `test_fbp_local_hook.sh` | pre | required; forsgren's own (forsgren#290, not canon): the optional ignored `.fbp-local.sh` that `FBP.sh` and `sfl.sh` source before the first gate, run against the real scripts: no hook changes nothing and prints nothing, the `TMPDIR` a hook exports reaches a gate, a failing hook stops with a `❌` line naming it before any gate (and, for FBP, any commit), and `git add -A` under this repository's ignore file leaves it unstaged; 5 mutation proofs (the hook run as a child process and a hook failure ignored, each in both scripts, and an ignore file without the line) |
| 54 | gate wiring | `test_gate_wiring.sh` | pre | required |
| 55 | CI phase runner self-test | `test_run_ci_phase.sh` | pre | required, `test_run_ci_phase v10` (v10: the test of `run_ci_phase v9`, a refactor of v8 with no behaviour change, forsgren#646 step 2; forsgren#646, decision #647 A, canon home forsgren: the one runner for forsgren and the sites; group row arguments within a safe set split by `read -r -a`, the default job, post rows in a named job, the group file checks, the checked temp file, the build-volume TMPDIR and gate selection only where their scripts exist, and `workflow_paths` per gate job read from the workflow, with three workflow mutations; forsgren#641: the gate jobs are read from quality.yml; forsgren#574: the `report-dir`, cancel and workflow-path cases) |
| 56 | go mod tidy self-test | `test_check_go_mod_tidy.sh` | pre | required |
| 57 | go mod tidy | `check_go_mod_tidy.sh` | pre | required |
| 58 | Go tests self-test | `test_check_go_tests.sh` | pre | required |
| 59 | Go tests | `check_go_tests.sh` | pre | required |
| 60 | Go coverage self-test | `test_check_coverage.sh` | pre | required |
| 61 | Go coverage | `check_coverage.sh` | pre | required |
| 62 | Go tool helper self-test | `test_lib_go_tool.sh` | pre | required |
| 63 | Go test duplication self-test | `test_check_test_dupl.sh` | pre | required |
| 64 | Go test duplication | `check_test_dupl.sh` | pre | required |
| 65 | Go file length self-test | `test_check_file_length.sh` | pre | required |
| 66 | Go file length | `check_file_length.sh` | pre | required |
| 67 | Go vulnerabilities self-test | `test_check_govulncheck.sh` | pre | required; documented exception: offline skip (see below) |
| 68 | Go vulnerabilities | `check_govulncheck.sh` | pre | required; documented exception: offline skip (see below) |
| 69 | Go dead code self-test | `test_check_deadcode.sh` | pre | required |
| 70 | Go dead code | `check_deadcode.sh` | pre | required |
| 71 | lint-coverage self-test | `test_check_lint_coverage.sh` | pre | required, `test_check_lint_coverage v3` |
| 72 | lint coverage | `check_lint_coverage.sh` | post | required, `check_lint_coverage v2` |
| 73 | npm-audit self-test | `test_npm_audit_check.sh` | pre | required, `test_npm_audit_check v4`; documented exception: one dated advisory (see below) |
| 74 | npm audit | `npm_audit_check.sh` | pre | required, `npm_audit_check v5`; documented exception: one dated advisory (see below) |
| 75 | manifest-covers-site self-test | `test_required_pages_covers_site_selftest.sh` | pre | required, `test_required_pages_covers_site_selftest v1` |
| 76 | manifest covers site | `test_required_pages_covers_site.sh` | post | required, `test_required_pages_covers_site v1` |
| 77 | quality trigger scope | `test_quality_trigger_scope.sh` | pre | required, `test_quality_trigger_scope v3` |
| 78 | quality runner pins | `test_quality_runner_pins.sh` | pre | required; forsgren's own (not canon): `test_quality_trigger_scope.sh` is the sites' shared `test_quality_trigger_scope v3`, byte-identical; this one pins push and `pull_request` on `main` with no `paths` or `paths-ignore` filter, no `pull_request_target`, `workflow_dispatch`, and each job on its image (`ubuntu-latest` for the Linux jobs, `macos-latest` for the others) with at most 5 macOS jobs starting together, mutation proofs on synthetic workflows (forsgren#240, forsgren#447) |
| 79 | stray tracked files | `test_no_stray_tracked_files.sh` | pre | required, `test_no_stray_tracked_files v3` |
| 80 | quality-report render | `test_render_quality_report.sh` | pre | required, `test_render_quality_report v3`; the renderer is `render_quality_report v3` |
| 81 | quality-run summary | `test_render_quality_summary.sh` | pre | required |
| 82 | gate-failure summary | `test_summarize_gate_failure.sh` | pre | required |
| 83 | sfl drives from the order file | `test_sfl_drives_from_order_file.sh` | pre | required |
| 84 | step table | `test_render_step_table.sh` | pre | required, `test_render_step_table v5` |
| 85 | FBP commit-message block | `test_fbp_commit_message.sh` | pre | required |
| 86 | FBP build-site page count | `test_fbp_build_pagecount.sh` | pre | required |
| 87 | FBP aborted run | `test_fbp_aborted.sh` | pre | required |
| 88 | FBP abort exit | `test_fbp_abort_exit.sh` | pre | required |
| 89 | privacy-posture self-test | `test_check_privacy_posture.sh` | pre | required, `test_check_privacy_posture v8` |
| 90 | privacy posture | `check_privacy_posture.sh` | post | required, `check_privacy_posture v7` with `check_privacy_posture_urls v4` |
| 91 | repository-links self-test | `test_check_repo_links.sh` | pre | required |
| 92 | repository links | `check_repo_links.sh` | post | required |
| 93 | community-files self-test | `test_check_community_files.sh` | pre | required |
| 94 | community files | `check_community_files.sh` | pre | required |
| 95 | exit-trap completion self-test | `test_check_exit_trap_completion.sh` | pre | required, `test_check_exit_trap_completion v1` |
| 96 | exit-trap completion | `check_exit_trap_completion.sh` | pre | required, `check_exit_trap_completion v1` |
| 97 | exit-trap completion behaviour | `test_exit_trap_completion_behaviour.sh` | pre | required, `test_exit_trap_completion_behaviour v6` |
| 97a | pipe into grep -q self-test | `test_check_pipe_grep_q.sh` | pre | required, `test_check_pipe_grep_q v2` (forsgren#428; v2 forsgren#675: a copy in a work tree run from another directory scans its own tree, a copy outside any work tree exits 2 naming the cause, a mutation proof each): 16 fixture trees (every shape of a producer piped into a quiet grep red, `has`, a file operand, a here-string, `\|\|`, a comment, no quiet flag green), 6 mutation proofs, and `has` of `lib_has.sh` finding a pattern after 300 KB of output where the plain pipe loses it |
| 97b | pipe into grep -q | `check_pipe_grep_q.sh` | pre | required, `check_pipe_grep_q v2` (forsgren#428, found by #425; v2 forsgren#675: the root is the git work tree the script lives in, `git rev-parse --show-toplevel` from its own folder, and outside a work tree it exits 2 naming the cause): red when a script at the root or in `Scripts/` pipes a producer into `grep -q` (any flag cluster with q, `--quiet`); under pipefail grep leaving at its first match can kill the producer with SIGPIPE and a present pattern reads as missing. The cure is `has` from `Scripts/lib_has.sh` |
| 98 | markdown-links self-test | `test_check_markdown_links.sh` | pre | required, `test_check_markdown_links v2` |
| 99 | markdown links | `check_markdown_links.sh` | pre | required, `check_markdown_links v2` |
| 100 | script references self-test | `test_check_script_references.sh` | pre | required, `test_check_script_references v5` (forsgren#646: fixtures 31-35 for an optional script behind an existence test, mutation proofs G-J; forsgren#653: fixtures 36-38 for the frozen history ledger, mutation proofs K-M) |
| 101 | script references | `check_script_references.sh` | pre | required, `check_script_references v4` (forsgren#646: an absent script is accepted as optional only when every scanned file that names it tests that same path on a code line and no file holds it in another letter case; forsgren#653: the forward check no longer reads `SHIPPED.md`, in any letter case and any folder) |
| 102 | Node pin self-test | `test_node_pin.sh` | pre | required, `test_node_pin v1` |
| 103 | Node pin gate self-test | `test_check_node_pin.sh` | pre | required, `test_check_node_pin v1` |
| 104 | Node pin | `check_node_pin.sh` | pre | required, `check_node_pin v1` |
| 105 | Go toolchain pin self-test | `test_go_toolchain.sh` | pre | required |
| 106 | build-site self-test | `test_build_site.sh` | pre | required |
| 107 | starter page build self-test | `test_build_starter_page.sh` | pre | required |
| 108 | starter page links self-test | `test_check_starter_links.sh` | pre | required |
| 109 | starter page gates self-test | `test_starter_page_gates.sh` | pre | required |
| 110 | workflow node pin | `test_workflow_node_pin.sh` | pre | required, `test_workflow_node_pin v2` |
| 152 | dependabot config | `test_dependabot_config.sh` | pre | required; forsgren's own (forsgren#86): `.github/dependabot.yml` has `gomod`, `github-actions` and `npm` (forsgren#605) at `/`, a cron schedule, a commit-message prefix, groups, a 7-day cooldown on every entry (forsgren#677) and a comment per choice; the gomod golangci-lint/v2 group before go-modules (forsgren#738); 8 mutations (comments, cooldown, groups, npm, order, update-types, gomod group, gomod order) and the real file with each entry's cooldown at 3 days red |
| 152a | dependabot merge policy self-test | `test_dependabot_merge_policy.sh` | pre | required; forsgren's own (forsgren#664, step 1): stub gh, no network, every fail-closed case (author, head repository another or deleted, branch, a head that moved since the run, update category (a rule naming one dependency allows only it, forsgren#674, proven on a fixture config since forsgren#677), expected checks, mergeability, freshness, API errors, unreadable metadata, config, and since forsgren#668 the deny rules on a fixture config: a forsgren bump with Actions minor allowed not eligible, other Actions minors eligible, a group's second member, another case, a prefix, the changed workflow files' `uses:` lines, and every case it cannot read failing closed), read-only calls, 18 policy mutations (forsgren#668: the deny rule ignored, checked on the first member only, compared case-sensitively, an unreadable `uses:` line allowed, the workflow files not read), and the pin of `.github/dependabot-merge.conf` and of `dependabot_merge.yml`, since forsgren#666 a caller of the reusable `dependabot_merge_policy.yml` (the expected workflows as its trigger, the minimal permissions, exactly one zizmor ignore on the `workflow_run:` line, one job calling the local file with no steps of its own, the config, the switch as the mode, the one secret by name and never `secrets: inherit`) with 13 caller mutations, and of `dependabot_merge_token_check.yml` with 7 (the token printed, a push trigger, a write permission, a command trace, a GraphQL mutation, a REST write, GraphQL sent from a file), and its step run against a stub gh (forsgren#670: the pull request read allowed green, refused or with no pull request red) with 2 (going on after a refused read, no pull request taken as proof). `dependabot_merge_policy.sh` is a step of the reusable workflow |
| 152b | dependabot pull-request comment self-test | `test_dependabot_pr_comment.sh` | pre | required; stub gh, 3 mutations (the author filter, a failed listing ignored, no `--paginate`). `dependabot_pr_comment.sh` keeps the merge workflow's one comment |
| 152c | dependabot merge policy workflow pin | `test_dependabot_merge_policy_workflow.sh` | pre | required; forsgren's own (forsgren#666, step 1): the reusable `dependabot_merge_policy.yml` that installations and forsgren's own caller call: `workflow_call` alone, the inputs `settings-file` and `mode`, the one optional secret, the minimal permissions equal to the caller's, the job only for a Dependabot `workflow_run` of the caller's own repository on `ubuntu-latest`, forsgren's three scripts fetched at `job.workflow_sha` after a commit check (executed), never the caller's code, the settings from the default branch (executed: bad paths refused before any read, a failed read fails, the file handed over whole, its deny lines included, forsgren#668), the kill switch, the secret in the merge step alone, `--match-head-commit`, no job token (executed: an empty token fails), no expression in a `run:` block, no zizmor ignore; 50 mutations |
| 111 | npm lockfile sync self-test | `test_check_npm_lock_sync.sh` | pre | required, `test_check_npm_lock_sync v1` |
| 112 | npm lockfile sync | `check_npm_lock_sync.sh` | pre | required, `check_npm_lock_sync v1` |
| 113 | workflow-triggers self-test | `test_check_workflow_triggers.sh` | pre | required, `test_check_workflow_triggers v3` (forsgren#645: the job-level guard's red-first cases, the accepted and unsafe guard forms, needs:, steps-only and reusable workflows, 9 v3 mutation proofs each asserting its reason) |
| 114 | workflow triggers | `check_workflow_triggers.sh` | pre | required, `check_workflow_triggers v3` (forsgren#645: on `pull_request` a job off GitHub-hosted runners is allowed behind an accepted job-level guard against a fork's pull request, no exception row; the grammar is in the script's header) |
| 115 | DCO sign-off self-test | `test_check_dco.sh` | pre | required; since forsgren#725 also the exemption of registered automation identities: a listed identity that GitHub authenticated as the pusher or the pull request's opener is exempt, an impersonated one, an unlisted bot, a bot's sign-off and a list changed in the same push are red, one mutation proof per condition |
| 116 | metrics workflow | `test_metrics_workflow.sh` | pre | required |
| 117 | auto-update workflow | `test_auto_update_workflow.sh` | pre | required |
| 118 | starter page workflow | `test_starter_page_workflow.sh` | pre | required |
| 119 | vulncheck workflow | `test_vulncheck_workflow.sh` | pre | required |
| 120 | dispatch preview self-test | `test_dispatch_preview.sh` | pre | required; stub curl, no network, 3 mutation proofs. `dispatch_preview.sh` itself is run by the `preview` job of `quality.yml` (forsgren#222) |
| 121 | preview workflow | `test_preview_workflow.sh` | pre | required; pins the `preview` job of `quality.yml`, each pin proved by a mutant of the real file |
| 121a | parallel mutants library self-test | `test_lib_parallel_mutants.sh` | pre | required, `test_lib_parallel_mutants v5`; mutants run side by side in folders of their own, output in start order, a failing or aborting mutant fails the run (v3: in a later batch under `set -e` too, with its own status and folder, forsgren#629 CI red), the default cap (half the CPUs, 2 to 4), no `jobs` call, and the browser gate self-test runs its mutants through `lib_parallel_mutants.sh` (`lib_parallel_mutants v4`) (forsgren#382), and its plain cases too, none outside a case function, only the cases of its `SERIAL_CASES` list one after the other, with a mutation proof (v4, forsgren#632); v5 (forsgren#657, `lib_parallel_mutants v4`): the default wave is the smaller of that cap and one job per GB of available memory (`vm_stat` free plus inactive plus speculative pages on macOS, `MemAvailable` of `/proc/meminfo` on Linux), never below 1, said on stderr when memory lowers it; a set `MUTANT_JOBS` still wins; memory that cannot be read gives the CPU rule with one ⚠️ line, never a guess; the seam `MUTANT_MEM_AVAILABLE_KB`; both parsers from fixture text; 7 mutation proofs (the memory rule dropped, max instead of min, no floor of 1, a silent fallback, inactive pages left out, a fixed page size, `MemFree` for `MemAvailable`) |
| 122 | browser gate self-test | `test_gate_browser.sh` | pre | required, `test_gate_browser v43` (the merge of forsgren's v12 and the sites' v13 to v20, estate issue 629; v43: no case changes, the engine being five files (browser_gate v28) every proof's engine copy takes the sibling modules beside it, and the proofs D, E, O, Kd, Q, Kz, X, Z and Dh name the module that holds the line they change; v42: no case changes, the proofs C, Kd and Cr name the engine's new lines (browser_gate v27, Code Health); v41: no case changes, the proofs E and O name the engine's new stale-row lines (browser_gate v26, Code Health); v40: cases 69 to 71b and proof Ke, the browser's own controls inside one element (video and audio controls, date and time inputs) in the Tab walk of browser_gate v25, and the stale check of the keyboard rows named by its function in proof Kd; v39: cases 60 to 68d and proofs Kz, Ka, Kb, Kc and Kd, the zoom widths and the Tab walk of browser_gate v24 (forsgren#747); v38: case 59's seam ends the renderer with chrome://kill, no crash dump, instead of Page.crash, and the helper of proofs La and Lb is a mutant_ function (forsgren#715); v37: case 59, a page whose renderer is crashed during its check ends the run within 30 s with exit 1 and a FAIL naming the renderer (`browser_gate v23`), and proof Cr, the engine without its listener for the page's error event, is still running at 30 s and is ended there, never waiting for the 180 s protocol timeout, forsgren#710; v36: the main Chrome of a signal case is found by its pipe switch as well, past every shell or perl wrapper, on whole command lines (`ps -ww`), never the listing's own grep, which names the profile path too and came first once the PIDs wrapped (`lib_gate_browser_selftest v3`); case 53m pins it on a listing of the test, and proofs La and Lb, the lookup without the pipe switch filter and without the wrapper filter, each take a wrong PID there, forsgren#694; v35: case 53l, a fake Chrome that makes no code-sign clone folder at launch passes with one note that there is nothing to remove and no kept folder reported (`browser_gate v21`), and case 53h asserts that a Chrome that makes one gets no such note; case 52j, a SIGHUP to the wrapper during a launch that never finishes (a Chrome that never answers puppeteer), ends the run with exit 129 within 20 s, no Chrome and no profile (`browser_gate v22`), and a signal case starts its command with SIGINT, SIGTERM and SIGHUP at their default, since under nohup (as FBP is started) SIGHUP came in ignored, a shell cannot trap a signal it was started with ignored, and the wrapper dropped the SIGHUP of 52d and 52j, forsgren#682; v34: a site's v33 cases and proofs (site issue 94) with their ids, forsgren#674: a manifest with no page, without requiredPages, missing, and `FORSGREN_CHROME` naming no file end with exit 2 before anything is checked (58a to 58d); an engine that ends 0 after the launch without its OK line is red in the wrapper (55d); proofs V (no empty-manifest guard: an OK line for 0 pages) and W (no OK-line check: 55d green); v33: the real-Chrome signal cases run with Chrome's code-sign clone off and assert that it is off, its own command line and the feature's name in the installed Chrome, so no verdict reads the folder every Chrome on the machine shares; case 53g keeps its clone assertions on a parent of the test, and case 53j pins the check, forsgren#660; v32: case 54b's comment says why a replaced clone folder is told apart on Linux too, by its birth time beside its inode, since ext4 hands a freed inode out again (`browser_gate v19`), forsgren#642; v31: a signal case's TMPDIR is a folder of its own straight under the temp root, its side files under the self-test's folder, since on Linux Chrome's singleton socket lies in the profile and under that folder its path passed the 107 characters of a Unix socket, so Chrome aborted during the launch, forsgren#642; v30: `--shard N/M` runs the units `lib_isolation_shard.sh` deals to shard N by the seconds of `browser_gate_selftest_weights.txt` (case 8 with 19 to 21 and proof B, the `SERIAL_CASES` with their proofs as one unit), every case in exactly one shard, Quality's jobs `browser_1` and `browser_2`, and `--list` prints the cases and proofs a run starts, forsgren#641; v29: case 53f, Chrome killed during the launch while a helper of its group holds its pipe, ends the run within 10 s with a FAIL naming the death, its PID and exit status, and mutation proof Dh, the engine not hearing Chrome's process end, moved here from row 122a (its case 53f and proof D) so the sites test `browser_gate v17`, and no comment names a path only forsgren has (a site's script-references gate found one unresolved), forsgren#636; v28: proof S asserts the Chrome left alive, never which branch of the wait, each branch within 10 s, forsgren#630; v27: a signal case waits for its Chrome to end, not a fixed 10 s: 10 s while the node holding its pipe is alive, up to 60 s once the pipe's other end is closed, a bound hit named with the PIDs left, the node and the seconds; proof R runs with its Chrome stalled for 15 s and proof Rb shows the bound named, forsgren#630; v26: the plain cases run side by side too, each a case function on its own copy of its fixtures, in two batches through `lib_parallel_mutants.sh`, and only the cases of the named list `SERIAL_CASES` (the signal, kill and timing cases 52a to 54c and 53e, the clone cleanup 52h and 52i, and the proofs R, Rb, S, X and Z; since v29 also case 53f and proof Dh) one after the other between them, forsgren#632; v25: case 53e kills Chrome only after its load seam marks the end of the launch, so its three slowdowns are observed on a fast runner too, forsgren#629 CI red; v24: the cases that kill Chrome after the launch, 53d, 54b and 54c, wait for a mark their seam makes, never for a renderer or a timer, forsgren#629 CI red; v23 adds the exit cases 55a to 55c: output kept on a pipe, a named FAIL on an uncaught error or a signal); real Chrome and axe-core, fixture sites on 127.0.0.1, 20 mutations run side by side, up to 4 at once (forsgren#382), in the second batch; the exit cases 52a to 54c of the sites' line and 53f run before it and the proofs R, Rb, S, X, Z, Dh, La and Lb after it (31 mutations in all, V and W since forsgren#674, La and Lb since forsgren#694, Cr since forsgren#710), mutant functions too but each started and collected alone because their signal cases share the machine's Chrome and clone folders (the sites' proofs T and U are X and Z here); without `lib_gate_browser_selftest.sh` or `lib_parallel_mutants.sh` the file defines the helpers itself and says `skipped`; the layout-shift fixtures answer once they moved, the log shows seconds per case (forsgren#386); the delayed-delivery load, cases 54 to 57 and proofs T, U and Y (forsgren#611, #620). The exit cases moved to row 122a (forsgren#386, decision #411 A); the shared helpers are `lib_gate_browser_selftest.sh` (`lib_gate_browser_selftest v3`: v3 finds the main Chrome by its pipe switch as well, never the listing's own grep, forsgren#694; v2 adds the wait for a signal case's Chrome and the stall of proof R, forsgren#630) |
| 122a | browser gate process self-test | `test_gate_browser_process.sh` | pre | required, `test_gate_browser_process v9` (v9: the engine copies of proofs R, Rb and S take the sibling modules of browser_gate v28 beside them, no case changes; v8: a signal case starts its command with SIGINT, SIGTERM and SIGHUP at their default, so case 52d holds under nohup too, forsgren#682; v7: case 53k, a launch that fails before Chrome's process is seen ending (its pipe closed first, as on Linux) still names the death, Chrome's last lines on stderr and then the launch's own error (`browser_gate v19`), forsgren#642; v6: a signal case's TMPDIR straight under the temp root (the Unix socket path of Chrome's singleton on Linux), the singleton folders asserted where the platform puts them (in the profile on Linux, the system temp folder on macOS), proof V asserting on Linux that they go with the profile, and case 53j: a Chrome that dies during the launch is named with its last lines on stderr (`browser_gate v18`), forsgren#642; v5: case 53f and proof D moved to the canon self-test of row 122 as case 53f and proof Dh, forsgren#636; this self-test keeps what is forsgren's own; v4: case 53f, Chrome killed during the launch while a helper of its group holds its pipe, ends the run within 10 s with a FAIL naming the death, its PID and exit status, and mutation proof D, proof S asserting the Chrome left alive in either branch of the wait within 10 s and proof Sb forcing the closed-pipe branch, forsgren#630; v3: a signal case waits for its Chrome with the named bounds of `lib_gate_browser_selftest v2`, proof R runs with its Chrome stalled for 15 s and proof Rb shows the bound named, forsgren#630); the exits of the browser gate, split from row 122 (forsgren#386, decision #411 A) and run in Quality's `browser_2` job, after row 122's `--shard 2/2` (forsgren#641): SIGTERM, SIGINT, SIGHUP to the wrapper, SIGTERM to node, SIGKILL to node (52a-52f), Chrome killed mid-run (53) and during the launch (53c), each with no Chrome and no profile folder left, the singleton folders of the case's own Chrome counted and removed, never another Chrome's (forsgren#613), a Chrome dying during the launch named with its stderr whichever error comes first (53j, 53k, forsgren#642), and 6 mutation proofs (V, W, R, Rb, S, Sb); the run is mid-run before any signal (forsgren#381, #383, #386, #443) |
| 123 | browser gate | `gate_browser.sh` | post | required, `gate_browser v7` + forsgren#642 (the default baseline per platform, `lib_browser_baseline.sh`: `browser_gate_baseline.txt` on macOS, `browser_gate_baseline_linux.txt` on Linux; v7: exit 0 is green only with the engine's OK line, exactly once, naming at least one page, one variant and pages x variants checks, else exit 2, forsgren#674, which takes in a site's v6, site issue 94) on the engine `browser_gate v28` (v28: Code Health, no behaviour change: the engine is five files, `browser_gate.mjs` and the sibling modules `browser_gate_page.mjs`, `browser_gate_baseline.mjs`, `browser_gate_chrome.mjs` and `browser_gate_basics.mjs`; the functions moved to modules of fewer than 90 functions each, and the complexity that the v27 merges had raised is undone; v24: the sideways check also at 640x800 and 320x568, 200 and 400 percent zoom, and the Tab walk with the `keyboard` baseline row, forsgren#747; v23: a page whose renderer ends during its check is named at once, `could not be checked: its renderer ended during the check`, the page closed when puppeteer reports the crash, instead of a 180 s protocol timeout naming only the timeout, forsgren#710; v22: a signal during the launch ends Chrome's group at once when its process is known from its spawn, instead of waiting for the launch up to 30 s, forsgren#682; v21: a Chrome that makes no code-sign clone folder at launch (Chrome 157 on macOS) gets one note on stderr that there is nothing to remove, instead of a folder reported as kept for the nightly cleanup; one new folder is removed and more than one kept with its reason as before, forsgren#682; v20: one helper races a promise against a timer wherever the engine waits with a limit, every limit, outcome and message unchanged, each timer cleared however the race ends, forsgren#649; v19: a launch whose own error comes before Chrome's process end still names the death, waiting for it at most 2 s, with the launch's error after Chrome's lines, and a code-sign clone folder is the same one only with the same inode and birth time, forsgren#642; v18: a Chrome that dies during the launch is named with its last lines on stderr, forsgren#642; v17: a Chrome that dies during the launch ends the run at once, whoever holds its pipe, with a FAIL naming its PID and exit status, forsgren#630; v16: every exit waits for its output to be taken; v5: a signal-killed engine is named) (the merge of forsgren's v6 to v8 and the sites' v9 to v14: Chrome's process group ended and zombies not counted, the code-sign clone folder removed, every kept clone folder named with its reason and a helper of the gate's own Chrome waited for, 3 s (site issue 63), test seams `FORSGREN_GATE_BROWSER_HOOK`, `FORSGREN_GATE_CLONE_PARENT` and `FORSGREN_GATE_PS_LISTING`, estate issue 629; one delayed-delivery load per page, the HTML in 4 pieces 150 ms apart, forsgren#611, the server waiting for the page's paint between pieces, forsgren#620; sideways scrolling, forsgren#350; CLS interval from the load, forsgren#377; Chrome closed on every exit, forsgren#381; Chrome watched from the launch, forsgren#386); the exceptions are empty, the baseline holds one sideways row (decision #364), one variant (see below) |
| 124 | browser gate (fixture site) self-test | `test_gate_browser_fixture.sh` | pre | required; real Chrome and axe-core, fixture sites on 127.0.0.1, 3 mutation proofs (forsgren#226, forsgren only, not canon) |
| 125 | browser gate (fixture site) | `gate_browser_fixture.sh` | post | required; the browser gate's engine on the site rendered from the made-up fixture of `Scripts/testdata/fixture_site/` by `build_fixture_site.sh`, with its own baseline, `browser_gate_fixture_baseline.txt` on macOS and `browser_gate_fixture_baseline_linux.txt` on Linux (forsgren#226, #642, forsgren only, not canon) |
| 125a | browser gate (TBD tables) self-test | `test_gate_browser_tbd_tables.sh` | pre | required; forsgren only (forsgren#626, not canon): real Chrome and axe-core on a fixture page with two tables, an overflow of table 2 red at 1280x800 and 390x844 and named table 2 on its own, 2 mutation proofs |
| 125b | browser gate (default TBD fixture) self-test | `test_gate_browser_fixture_default.sh` | pre | required; forsgren only (forsgren#626, not canon): real Chrome and axe-core on the fixture site rendered without `tbd_figures: all`, green on the variant's baseline, red one pixel under it at both widths, red for the `all` layout
| 125c | browser gate (default TBD fixture) | `gate_browser_fixture_default.sh` | post | required; forsgren only (forsgren#626, not canon): the fixture gate's engine on the TBD page rendered from `Scripts/testdata/fixture_site_default/` (the fixture config without `tbd_figures`), with its own manifest and shrink-only baseline `browser_gate_fixture_default_baseline.txt`: the default TBD table must not grow horizontally |
| 125d | browser gate baseline choice self-test | `test_gate_browser_baseline.sh` | pre | required; forsgren only (forsgren#642, not canon): `gate_browser.sh` and `gate_browser_fixture.sh` read the baseline of their platform through `lib_browser_baseline.sh` (`uname -s`): the macOS file on Darwin, the `_linux.txt` file on Linux, exit 2 naming any other platform, a baseline given as the fourth argument on any; since forsgren#674 also that exit 0 from the engine is green only with its one OK line naming at least one page, one variant and pages x variants checks (no OK line, 0 pages, variants or checks, fewer checks, two OK lines: exit 2); each wrapper run with `uname` and `node` faked on PATH, no Chrome; 3 mutation proofs (a wrapper that always reads the macOS file, a library that falls back to it on an unknown platform, a wrapper that takes exit 0 as green without the OK line) |
| 156 | browser gate inputs self-test | `test_gate_inputs.sh` | pre | required; forsgren's own (forsgren#262, step 1 of 3, not canon): `Scripts/gate_inputs.txt` lists what each of the four browser rows reads (the non-script inputs written out, `*_test.go` and `testdata/` of the Go trees excluded, the script inputs by closure); every label has a row, every listed path exists, every gate's script closure is listed, and the guard holds that no `go:embed` line, nothing `go list` says go build embeds, and no build script reads `testdata/` or a test file; 7 mutation proofs |
| 157 | browser gate selection self-test | `test_gate_select.sh` | pre | required; forsgren's own (forsgren#262, step 2 of 3, not canon): `gate_select` of `Scripts/lib_gate_select.sh` (the canon `lib_gate_select v2` since forsgren#651, decision #650 C) in throwaway repositories (nothing changed, an input, a test file, a file no list names, markdown, untracked, staged, committed, Quality, forced, no origin/main, a failing `git ls-files` running every gate, an unlisted label; on the real list, only `sfl.sh` or only `FBP.sh` skips the four browser rows, forsgren#284); 14 mutation proofs. sfl.sh calls it before each browser row (row 158) |
| 158 | browser gate skip self-test | `test_sfl_gate_skip.sh` | pre | required; forsgren's own (forsgren#262, step 3 of 3, not canon): the real `sfl.sh` in throwaway repositories with fake browser rows: a docs-only change skips all four (not run, counted, `⏭ skip`, named with the reason, logged in `.build/sfl-skips.log`), a change to the gates' inputs runs the two gates, `SFL_GATE_SELECT_FULL=1` runs all four and pre empties a stale log, and `run_ci_phase.sh` runs all four; 3 mutation proofs |
| 126 | live check self-test | `test_live_check.sh` | pre | required, `test_live_check_selftest v1`; stub curl, no network. The live check itself, `live_check.sh` (`live_check v1`), is not a gate: it needs the deployed site and runs only in the live-check job of `starter_page.yml` |
| 127 | release plan self-test | `test_release_plan.sh` | pre | required; fixture data, no gh, 4 mutations. The plan itself, `release_plan.sh`, is not a gate: the Release workflow of forsgren#221 step 2 runs it |
| 129 | release quality self-test | `test_release_quality.sh` | pre | required; stub gh, 3 mutations. `release_quality.sh` is a step of the Release workflow, not a gate |
| 131 | release publish self-test | `test_release_publish.sh` | pre | required; stub gh, 3 mutations. `release_publish.sh` is a step of the Release workflow |
| 132 | release pins self-test | `test_release_pins.sh` | pre | required; a stub of the git-data API over the real template files of an earlier release, 13 mutations. `release_pins.sh` is a step of the Release workflow |
| 133 | release report self-test | `test_release_report.sh` | pre | required, 4 mutations (the failed step inferred from the log, a template failure without the resume instruction). `release_report.sh` is the last step of the Release workflow |
| 134 | release precheck self-test | `test_release_precheck.sh` | pre | required; `release_precheck.sh` runs the real `release_plan.sh --all` and `release_report.sh --table` on seam data: every kind of block named at once, ready issues listed, exit 0 or 1 as the plan, read-only, and the table equal line for line to the Release run page's for each kind of block; 4 mutations (no `--all`, open issues with commits ignored, exit 0 whatever the plan said, a hand-written table) (forsgren#231) |
| 134a | release check self-test | `test_release_check.sh` | pre | required; `release_check.sh` runs the real `release_plan.sh auto --all` on seam data and adds the stray `*** RED ****` commit; one line per finding, exit 1, `release check: OK, bump=<kind>`; 6 mutations (no RED look, a subject that merely holds the marker, no issue named, plan findings dropped, exit 0 with findings, a fixed bump) (forsgren#445) |
| 135 | release resume self-test | `test_release_resume.sh` | pre | required; stub gh and a throwaway repository, 3 mutations. `release_resume.sh` finds what a `resume: pins` run continues with (no `resume: publish` since forsgren#237 step 5b); it is a step of the Release workflow |
| 136 | release token expiry self-test | `test_release_token_expiry.sh` | pre | required; stub gh, injected clock, 5 mutations (each tier edge, a header taken as fine). `release_token_expiry.sh` is a step of the Release workflow |
| 136b | token expiry probe self-test | `test_probe_token_expiry.sh` | pre | required; stub curl, no network, 3 mutation proofs, and the pin of `token_expiry_probe.yml` (forsgren#269). `probe_token_expiry.sh` is the step of that workflow |
| 137 | release verify pin self-test | `test_release_verify_pin.sh` | pre | required; 3 mutations. `release_verify_pin.sh` reads a pin pull request (only the pins of both callers, to this release) and is a step of the Release workflow |
| 137a | release verify install self-test | `test_release_verify_install.sh` | pre | required; stub go and stub rm, 3 mutations (any module version accepted, no retry, the module cache removed without making it writable). `release_verify_install.sh` checks that `go install` at the released sha reports the release; the Release workflow runs it from forsgren#237 step 5b |
| 137b | release agent proofs self-test | `test_release_agent_proofs.sh` | pre | required; 2 mutations (the arrow form not read, a missing proof line taken for proved), and the real agent files held to one common major. `release_agent_proofs.sh` is called by `release_plan.sh` when the planned bump is a major |
| 138 | release metrics self-test | `test_release_metrics.sh` | pre | required; stub gh, 4 mutations (merging more than the pins, no wait, a red run taken for done, a second run next to a green one). `release_metrics.sh` merges the pin pull request and runs forsgren in forsgren-metrics until green |
| 139 | release workflow | `test_release_workflow.sh` | pre | required; pins `.github/workflows/release.yml`: trigger, permissions, actions, order, commands, ids and outcomes, resume, the secret, no tag made by hand; 39 mutations |
| 139a | release removed names | `test_release_removed_names.sh` | pre | required; forsgren's own (forsgren#263): no tracked file but SHIPPED.md names the removed bump scripts and words, and quality.yml has no scope input; split out of the release workflow pin because it reads every tracked file, so it always runs; 5 mutations |
| 143 | quality summary first | `test_quality_summary_first.sh` | pre | required; pins that no step before `Render summary and report` writes the run summary of `.github/workflows/quality.yml` and that the step writes the headline before the gate table, 4 mutations (a gate step writing the page, the short Quality note writing it directly, the table before the headline, a baselines step moved before the summary step) (forsgren#233) |
| 144 | step summary isolation | `test_step_summary_isolation.sh` | pre | required; every self-test that names a script appending to `$GITHUB_STEP_SUMMARY` is run with that variable pointing at a decoy file in the calling shell, and the decoy must stay empty, so fixture output never reaches the real run page of the Quality run; 2 mutations (a self-test on the harness, a self-test off it) (forsgren#233); locally sfl skips it when a commit touches none of the files `Scripts/gate_inputs.txt` lists for it (forsgren#264), Quality runs it always |
| 145 | git sandbox isolation self-test | `test_git_sandbox_isolation.sh` | pre | required; runs the git-using self-tests with `GIT_DIR`, `GIT_WORK_TREE` and `GIT_INDEX_FILE` pointing at a decoy repository with a decoy origin, and requires both unchanged (forsgren#228); locally (`GITHUB_ACTIONS` unset) only the self-tests whose own file or any file they name changed against `origin/main`, saying `isolation: N of M self-tests affected`; Quality runs all, each once under the decoy with `GIT_DIR` and `GIT_INDEX_FILE` and the leak check after that single run, where local runs twice (forsgren#251) |
| 153 | git sandbox isolation scope self-test | `test_git_sandbox_isolation_scope.sh` | pre | required; the isolation gate in a throwaway repository: nothing changed, a self-test, a script it calls, a script that calls, a staged, an untracked and a committed change, a harness change (all), an unrelated file, Quality (all), no `origin/main` (all) and a forced full run, Quality running each self-test once (local twice) and a leaking self-test (config, origin refs, own refs, no work tree) turning that single run red with its reason, a Go-only change selecting nothing while no non-test Go file starts a program, the same change plus a non-test file importing `os/exec` selecting the Go-running self-test, a `_test.go` importing it not counting, 10 mutations (called scripts not followed, queue not extended, Quality filtered too, untracked ignored, no message when none is affected, harness change not widening, single-run mode removed, single run not under the decoy, exec check never true, exec check always true) (forsgren#251, forsgren#258); the shards balanced by `git_sandbox_isolation_weights.txt` (forsgren#446), case 25 red when that file is missing or lists none of the self-tests, never green on two empty sums (v4, mutations O and P, forsgren#633); canon v5 (forsgren#651, decision #650 C): mutation D empties the untracked line of the canon `lib_gate_select v2` |
| 154 | quality jobs pin | `test_quality_jobs.sh` | pre | required; forsgren's own (forsgren#259): pins the job layout of `quality.yml` (the lint, isolation and browser jobs with the main job's setup, `run_ci_phase.sh` called with the job name, the gates of `ci_job_groups.txt`, each job's hand-over, the report job's `needs:`, each gate job's result in its status and the merge, one Quality workflow and no `continue-on-error`, the Release reading the run's conclusion; forsgren#282: the lint job), 38 mutations |
| 155 | merge quality report self-test | `test_merge_quality_report.sh` | pre | required; forsgren's own (forsgren#259): `merge_quality_report.sh` hands over, merges the jobs' rows and details into the one report, refuses a gate reported by two jobs and judges the run's status from the jobs' results, 2 mutations; since forsgren#686 also `view`, each workflow's part of the order and group files, 2 more mutations |
| 162 | sfl self-test skip self-test | `test_sfl_selftest_skip.sh` | pre | required; forsgren's own (forsgren#686): `Scripts/selftest_rows.sh` names exactly the rows of the self-tests' workflow, the real `sfl.sh` skips them by default, counts its steps without them and prints the one line FBP repeats, `--with-selftests` and `SFL_WITH_SELFTESTS=1` run every row, and the real files skip exactly the rows of the self-test rule; 8 mutations. Runs in `selftests.yml` |
| 163 | self-tests failure issue self-test | `test_selftests_failure_issue.sh` | pre | required; forsgren's own (forsgren#686): `Scripts/open_selftests_failure_issue.sh` against a stub gh opens one unlabelled issue per red Self-tests run, none for a rerun, is red when gh fails and refuses a malformed input; 2 mutations. Runs in `selftests.yml` |
| 164 | report dispatch self-test | `test_report_dispatch.sh` | pre | required; forsgren's own: `Scripts/dispatch_report.sh` against a stub curl sends a Self-tests run's start and outcome as a repository_dispatch (event_type `forsgren-report`, five string values, six with the run's checks, or kind quality's start from Quality's `report_start` job (kind and status alone) and its result from Quality's report job (conclusion, cancelled included, with its checks or, without a count, without them), checked before any request; checks 0 or 1 to 7 digits, never XX) to the repository the secret `REPORT_TARGET_REPO` names with the secret `REPORT_DISPATCH_TOKEN` only, 204 only, the token on stdin, skipped with a warning when either is not set; `Scripts/selftests_counts.sh` counts the rows of `Scripts/selftest_rows.sh` that reported, of all of them; the two steps of `selftests.yml`, `quality.yml`'s `report_start` job and the checks step of its report job; 10 mutations and 4 workflow mutations. Runs in `selftests.yml` |
| 165 | self-tests superseded self-test | `test_selftests_superseded.sh` | pre | required; forsgren's own (forsgren#744): `Scripts/selftests_superseded.sh` against a stub gh says `newest` or `superseded <id> <sha>` from the run list of selftests.yml on main (any newer run, any status; the newest named), is red with nothing on stdout when the API fails, and refuses a malformed argument; 3 mutations |
| 146 | git sandbox guard self-test | `test_git_sandbox_guard.sh` | pre | required; every git-using `test_*.sh` sources `lib_git_sandbox.sh`, 1 mutation (forsgren#228) |
| 148 | static block self-test | `test_sfl_static_block.sh` | pre | required; a fake gate set in a throwaway root, the real `sfl.sh`, `run_ci_phase.sh` and a sandboxed `FBP.sh`: a red gate in the static block (`#! static-block-start` / `#! static-block-end` in the order file) is followed by the rest of the block, then every later gate is skipped and named, the summary says `stopped after the static block`, FBP skips the build and the POST gates, named, and CI still runs every row; 2 mutations (the boundary ignored, skipped gates not named) (forsgren#231) |
| 149 | commit messages self-test | `test_check_commit_messages.sh` | pre | required; forsgren's own (forsgren#213): `check_commit_messages.sh` runs the private-names matcher (`check_private_names.sh --message -`) on the message of every commit a pull request or a push brings, in the second job of `dco.yml`; a throwaway repository with made-up names; 2 mutations (only the last commit judged, a before the checkout lacks skipped) |
| 150 | privacy-pages self-test | n/a | n/a | n/a: there is no privacy-pages gate here to self-test |
| 151 | privacy pages | n/a | n/a | n/a: static generated page - numbers and dates only; no forms, no analytics or tracking, no cookies or storage, no third-party assets or embeds; nothing personal is collected or processed - and the privacy-posture gate above re-proves that every run rather than leaving it asserted |

## Documented exceptions

Each one excuses one thing. The gate still runs and still fires everywhere
else, and a row without a reason is red.

| Gate | What is excused | Where it is recorded |
|------|-----------------|----------------------|
| Go vulnerabilities | when the vulnerability database does not answer, the gate prints a SKIP line and exits 0, never the OK line of a pass. The scheduled run sets `FORSGREN_VULN_DB_REQUIRED=1`, which turns the skip into a red | the header of [Scripts/check_govulncheck.sh](../Scripts/check_govulncheck.sh) and [.github/workflows/vulncheck.yml](../.github/workflows/vulncheck.yml), against forsgren#87 |
| npm audit | one dated advisory: GHSA-ph72-6qx5-m2gq (glob, dev only through htmlhint), re-check 2027-01-07 | [Scripts/npm_audit_exceptions.txt](../Scripts/npm_audit_exceptions.txt), against forsgren#755 |

The other exception files are empty, with the rule for a row in their header:
[Scripts/htmlhint_exceptions.txt](../Scripts/htmlhint_exceptions.txt),
[Scripts/privacy_posture_exceptions.txt](../Scripts/privacy_posture_exceptions.txt),
[Scripts/workflow_trigger_exceptions.txt](../Scripts/workflow_trigger_exceptions.txt)
and
[Scripts/required_pages_exclusions.txt](../Scripts/required_pages_exclusions.txt).
zizmor has no suppression either ([.github/zizmor.yml](../.github/zizmor.yml)).

The browser gate has three data files: [Scripts/browser_gate_variants.txt](../Scripts/browser_gate_variants.txt)
(`name|how`, one row here, `light|scheme:light`), and two with no rows because
forsgren has no finding and no external embed:
[Scripts/browser_gate_baseline.txt](../Scripts/browser_gate_baseline.txt)
(a shrink-only baseline: `axe|variant|page|rule|selector|reason`,
`cls|variant|page|value|reason`, a reason on every row) and
[Scripts/browser_gate_exceptions.txt](../Scripts/browser_gate_exceptions.txt)
(`resource|reason`, `external|url prefix|reason`). A row is added only by a
ruling; a missing file is exit 2.

## Checks outside the order file

- **gofmt fix**: `FBP.sh` runs `gofmt -w` before sfl; sfl and CI only check.
- **Tool install, npm install sync, the opening pull** (`git pull --ff-only`,
  or a rebase when nothing overlaps, forsgren#283): sfl only, local
  steps with their own self-tests in the order file (`install_tools`,
  `npm_sync_install`, `sfl_pull`).
- **DCO sign-off**: `.github/workflows/dco.yml` on pull requests and pushes
  to main, with its self-test in the order file. It is the one place that
  knows the account GitHub authenticated, so it alone decides the exemption
  of a registered automation identity (forsgren#725); FBP.sh only leaves
  the sign-off off locally.
- **Private names in commit messages** (forsgren#213): the second job of
  `.github/workflows/dco.yml`, `Scripts/check_commit_messages.sh`, with its
  self-test in the order file.
- **Scheduled vulnerability scan**: `.github/workflows/vulncheck.yml` runs the
  Go vulnerabilities gate daily (dispatched by the estate dispatcher), shown in the order file by
  `test_vulncheck_workflow.sh`.
- **Preview deploy start**: the `preview` job of `.github/workflows/quality.yml`
  starts the preview repository's deploy after a push to main, only when every
  other job succeeded, through `Scripts/dispatch_preview.sh`; the order file
  shows it by `test_dispatch_preview.sh` and `test_preview_workflow.sh`. A
  start that does not answer 204 fails the run.
- **Fix mode**: sfl exports `GATE_FIX=1`. Gates that can repair what they find
  (the npm audit heal, the Stylelint source-CSS fix) do so only when it is
  set. CI never sets it, so CI only checks.

## The Go-tool gates (forsgren#216)

Go lint, Go test duplication, Go vulnerabilities and Go dead code each run a
tool pinned by a `tool` directive in `go.mod` plus `go.sum`; the versions are
explicit there and never move with this change. They resolve and run it
through one sourced helper, [Scripts/lib_go_tool.sh](../Scripts/lib_go_tool.sh):
the tool path is what `go tool -n <tool>` prints on stdout and nothing else
(its download lines on stderr stay in the log, forsgren#210), it must be an
executable file, and the tool's own exit code comes back unchanged. Each gate
keeps its own messages, exit codes and skip rules.

[Scripts/test_lib_go_tool.sh](../Scripts/test_lib_go_tool.sh) proves the helper
with a stub `go`, and a mutation each for a helper that captures stderr into
the path, one that swallows the tool's exit code and one that skips the
executable check. Each of the four gate self-tests has a case where the tool
itself exits non-zero and the gate must be red, and a mutation proof that the
same case turns green with the exit code swallowed.

## The rules

- **Fix locally, check in CI.** A tool that can fix things runs with its fix
  in the local build only. CI only checks, and a gate that changes the tree in
  CI is red.
- **Identical scripts, with canon lines.** A shared script carries
  `# canon: <id> v<n>`. A repository-specific value lives in data or in an
  argument, not in an edited copy. Where a script must differ, the reason is
  written in it.
- **Files the sites copy byte for byte: `browser_gate.mjs` and the sibling
  modules.** Since browser_gate v28 the engine is five files in one folder
  (`Scripts/browser_gate.mjs`, `Scripts/browser_gate_page.mjs`,
  `Scripts/browser_gate_baseline.mjs`, `Scripts/browser_gate_chrome.mjs` and
  `Scripts/browser_gate_basics.mjs`), each with its own `// canon:` line. A
  site copies all five or none: the main module imports the others from its
  own folder, and a site's own sync list, gate inputs and self-test copies name
  every one of them.
- **A version line declares, a test shows.** Each gate's self-test, with
  mutation proofs in weakened copies, is what shows the behaviour.
- **The gate count is a ratchet.** `MIN_GATES`, the one value line of
  `Scripts/gate_wiring_floor.txt` that `Scripts/test_gate_wiring.sh` reads,
  is the floor for the number of rows in the order file: fewer rows is red,
  more is green with the warning "Raise MIN_GATES from X to Y". It goes up
  when a row lands and never goes down to clear a red.

## The language gate (forsgren#220)

The gate (row 123, `Scripts/gate_language_pages.sh` running the canon
`Scripts/gate_language.sh`) checks the text a visitor reads on every generated
page, the metrics site and the starter page, with LanguageTool 6.8 in `en-GB`
(`Scripts/language_settings.txt`), plus the values of `alt`, `title` and
`aria-label`. The canon gate checks one directory and a row names a script, so the
wrapper puts both in one temporary directory, the starter page as
`starter/index.html`. It does not check `<head>`, `script`, `style`, `pre` or `svg`.

- **Local only.** LanguageTool runs on this machine under `sandbox-exec` with the
  network denied, so no page text can leave it. A missing LanguageTool, Java or
  sandbox-exec is red in both modes. The version is pinned by
  `language_tool_version`; another version is red.
- **Mode `enforce`.** A finding that is not allowlisted or baselined is red, and so
  is a baseline row whose finding is gone.
- **Data.** [Scripts/language_allowlist.txt](../Scripts/language_allowlist.txt)
  (6 words: the product name in two spellings, the standard's name, one surname,
  the template repository name, a robots keyword) and
  [Scripts/language_baseline.txt](../Scripts/language_baseline.txt) (13 rows, 13
  findings, each with its reason). The measurement found no real error; the one
  style hint (`By default` without a comma) is accepted as written.
- **Tool in CI.** CI runs on GitHub's `macos-latest`, which has no LanguageTool.
  `Scripts/required_tools.txt` lists `languagetool`, so the Install tools step
  installs it from Homebrew with its own keg-only `openjdk@17` (no other job sees
  a changed Java), the same as a local sfl run. The ruling's plan was the official
  zip checked against a recorded SHA-256, but languagetool.org publishes no 6.8
  zip: its download directory ends at 6.6 (`LanguageTool-stable.zip` is 6.6), and
  the pin would then differ from the version a local run uses. If the zip is
  wanted later, the pin has to move to a published version on both.

## The baselines on the Quality run page (forsgren#220)

`Scripts/report_baselines.sh <section>` (`report_baselines v6`) renders one
gate's baseline data as markdown tables, to stdout and to `$GITHUB_STEP_SUMMARY`.
Quality has one step per section after the report, each `if: always()` so it shows
when a gate is red, pinned by name in `Scripts/test_gate_wiring.sh` (its baseline steps pin, called by `Scripts/gate_wiring_local_cases.sh`):
`Language baselines` (rows with the sentence where the text is used, and the allowlist words), `Browser baselines` (axe rows,
CLS rows, sideways rows, counts by rule and by page) and `Image baselines`. forsgren has no image
size gate, so that step prints that this site has no such file; that is correct
and stays. The sentence is not stored in the baseline: the report finds each row's recorded
context in the visible text of the row's own page, extracted by the gate itself
(`gate_language.sh --text`), and shows the enclosing sentence, bounded by `.`,
`!`, `?` or the paragraph and cut near 200 characters with `…`. The pages are
`language_page_roots` of `Scripts/language_settings.txt`: here `.build/site` and
`starter=.build/starter`, the same layout the pages wrapper gives the gate, so a
starter page row is keyed `starter/index.html`. Quality's baseline steps run after
the POST gates, so the built pages exist. A missing page or context says so
without failing the step. It reads data files and runs no gate; an unreadable file or a
malformed row fails the step. Its self-test is the PRE row 124.

## The ratchet today

`MIN_GATES` is 178 since the self-test skip of sfl and the self-tests' failure issue self-tests (forsgren#686); since forsgren#689 the value and the steps from 115 are in `Scripts/gate_wiring_floor.txt`. At 162 it equalled the 162 rows of the order file (158 with a
script and 4 `n/a` rows; the pipe into grep -q gate and its self-test, forsgren#428,
made 160, the Linux tool install self-test, forsgren#427, made 161, and the browser
gate process self-test, forsgren#386, made 162). forsgren#215 brought it to 115 and the Go tool
helper self-test of forsgren#216 is the 116th; the browser gate and its
self-test (forsgren#205) made 118, and the live check self-test
(forsgren#205, step 2 of 2) made 119; the language gate, the pages wrapper's
self-test and the baseline report self-test (forsgren#220) made 123; the
self-tests of the release plan and the release bump (forsgren#221, step 1 of
2) made 125; the five self-tests of the release scripts and the pin of the
Release workflow (forsgren#221, step 2 of 2) made 131, and the resume
self-test made 132, the token expiry self-test made 133, and the self-tests of the pin check and of the
metrics merge (forsgren#221, step 5) made 135, and the two self-tests of the git
sandbox (forsgren#228) made 137, and the bump diff self-test (forsgren#230,
step 1) made 138, and the short Quality (forsgren#230, step 2: its runner and the pin
of the scope) made 140, and the preview deploy
script's self-test and the preview workflow pin (forsgren#222) made 142, and the
pre-check's self-test (forsgren#231, step 1) made 143, and the static block's self-test (forsgren#231, step 2) made 144, and the release pre-check's self-test (forsgren#231, step 3) made 145, and the pin that the run summary comes first (forsgren#233) made 146, and the isolation of the self-tests from the run summary (forsgren#233) made 147, and the Quality runner pins gate (forsgren#240, step 1) made 148, and the self-test and the gate of the browser gate on the fixture site (forsgren#226) made 150, and the commit messages self-test (forsgren#213) made 151, and the browser gate inputs self-test (forsgren#262, step 1 of 3) made 153, and the gate selection self-test (step 2 of 3) made 154, and the sfl gate skip self-test (step 3 of 3) made 155, and the FBP push-or-rebase self-test (forsgren#283, step 1 of 2) made 156, and the sfl pull rebase self-test (forsgren#283, step 2 of 2) made 157. The self-tests of the install check and the agent proofs (forsgren#237, steps 5a and 5b) made 153. The five self-tests of the bump, the commit, the bump diff, the short Quality and its scope pin (rows 128, 130, 140, 141, 142) went with the scripts they proved (forsgren#237, step 6), which brought it down to 148. The Dependabot configuration self-test (forsgren#86) made 149. The isolation scope self-test (forsgren#251, step 1) made 150. The temp helper self-test, the bare mktemp self-test and the bare mktemp gate (forsgren#612) made 167.
