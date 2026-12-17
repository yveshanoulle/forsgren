# Contributing to forsgren

New here? Start with [Getting started](docs/getting-started.md).

## Proposing a change

Open an issue first for anything larger than a typo, so the change can be
agreed before it is built. Then send a pull request against `main`. Every
change keeps the gates green: run `./FBP.sh --no-commit` (see [Working on forsgren](docs/development.md#working-on-forsgren)) before you push.

A pull request from outside the repository gets CI only after the
maintainer has approved its workflow run.

## What we check

Every run of the gates (`./FBP.sh`, and the Quality workflow in CI) checks the
following, in this order, each with the script that does it and the phase it
runs in (`pre` before the site is built, `post` on the built site). The list is
generated from [Scripts/gate_report_order.txt](Scripts/gate_report_order.txt) by
`./Scripts/render_gate_list.sh`, and a test fails when it differs. The Quality
run report shows how many checks each of them ran.

<!-- gate-list:start -->
- secret-scan self-test (`Scripts/test_check_secrets.sh`, pre)
- secret scan (`Scripts/check_secrets.sh`, pre)
- data guard self-test (`Scripts/test_check_data_guard.sh`, pre)
- data guard (`Scripts/check_data_guard.sh`, pre)
- private-names self-test (`Scripts/test_check_private_names.sh`, pre)
- private names (`Scripts/check_private_names.sh`, pre)
- gofmt self-test (`Scripts/test_check_gofmt.sh`, pre)
- gofmt (`Scripts/check_gofmt.sh`, pre)
- Go lint self-test (`Scripts/test_check_go_lint.sh`, pre)
- Go lint (`Scripts/check_go_lint.sh`, pre)
- actionlint self-test (`Scripts/test_check_actionlint.sh`, pre)
- actionlint forsgren cases self-test (`Scripts/test_check_actionlint_forsgren.sh`, pre)
- actionlint (`Scripts/check_actionlint.sh`, pre)
- shellcheck self-test (`Scripts/test_check_shellcheck.sh`, pre)
- shellcheck (`Scripts/check_shellcheck.sh`, pre)
- yamllint self-test (`Scripts/test_check_yamllint.sh`, pre)
- yamllint (`Scripts/check_yamllint.sh`, pre)
- zizmor self-test (`Scripts/test_check_zizmor.sh`, pre)
- zizmor (`Scripts/check_zizmor.sh`, pre)
- pinned yamllint self-test (`Scripts/test_lib_pinned_yamllint.sh`, pre)
- private-names secret sync self-test (`Scripts/test_sync_private_names_secrets.sh`, pre)
- private-names local file self-test (`Scripts/test_ensure_private_names_file.sh`, pre)
- sfl pull contract (`Scripts/test_sfl_pull.sh`, pre)
- sfl pull rebase self-test (`Scripts/test_sfl_pull_rebase.sh`, pre)
- npm manifest policy self-test (`Scripts/test_check_guardrail_packages.sh`, pre)
- npm manifest policy (`Scripts/check_guardrail_packages.sh`, pre)
- tool install self-test (`Scripts/test_install_tools.sh`, pre)
- Linux tool install self-test (`Scripts/test_install_tools_linux.sh`, pre)
- npm install sync self-test (`Scripts/test_npm_sync_install.sh`, pre)
- site-settings self-test (`Scripts/test_lib_site_settings.sh`, pre)
- HTMLHint self-test (`Scripts/test_gate_htmlhint.sh`, pre)
- HTMLHint (`Scripts/gate_htmlhint.sh`, post)
- Stylelint self-test (`Scripts/test_gate_stylelint.sh`, pre)
- Stylelint (`Scripts/gate_stylelint.sh`, post)
- Stylelint source-fix self-test (`Scripts/test_fix_source_css.sh`, pre)
- starter page build (`Scripts/build_starter_page.sh`, post)
- starter page HTMLHint (`Scripts/gate_htmlhint_starter.sh`, post)
- starter page privacy posture (`Scripts/check_privacy_posture_starter.sh`, post)
- starter page links (`Scripts/check_starter_links.sh`, post)
- language gate self-test (`Scripts/test_gate_language.sh`, pre)
- language pages wrapper self-test (`Scripts/test_gate_language_pages.sh`, pre)
- language gate (`Scripts/gate_language_pages.sh`, post)
- baseline report self-test (`Scripts/test_report_baselines.sh`, pre)
- required-pages self-test (`Scripts/test_validate_required_pages.sh`, pre)
- required-pages manifest (`Scripts/validate_required_pages.sh`, post)
- mutation: checkout pins (`Scripts/test_workflow_checkout_pins_mutations.sh`, pre)
- checkout pins (`Scripts/test_workflow_checkout_pins.sh`, pre)
- html-duplication self-test (`Scripts/test_check_html_dupl.sh`, pre)
- html duplication (`Scripts/check_html_dupl.sh`, pre)
- html duplication, generated page self-test (`Scripts/test_check_html_dupl_site.sh`, pre)
- html duplication, generated page (`Scripts/check_html_dupl_site.sh`, post)
- golden-pages self-test (`Scripts/test_check_golden_pages.sh`, pre)
- golden pages (`Scripts/check_golden_pages.sh`, pre)
- FBP --no-push self-test (`Scripts/test_fbp_no_push.sh`, pre)
- FBP push-or-rebase self-test (`Scripts/test_fbp_push_or_rebase.sh`, pre)
- temp helper self-test (`Scripts/test_lib_tmp.sh`, pre)
- bare mktemp self-test (`Scripts/test_check_bare_mktemp.sh`, pre)
- bare mktemp (`Scripts/check_bare_mktemp.sh`, pre)
- tmp failure stops self-test (`Scripts/test_tmp_failure_stops.sh`, pre)
- local hook self-test (`Scripts/test_fbp_local_hook.sh`, pre)
- gate wiring (`Scripts/test_gate_wiring.sh`, pre)
- CI phase runner self-test (`Scripts/test_run_ci_phase.sh`, pre)
- go mod tidy self-test (`Scripts/test_check_go_mod_tidy.sh`, pre)
- go mod tidy (`Scripts/check_go_mod_tidy.sh`, pre)
- Go tests self-test (`Scripts/test_check_go_tests.sh`, pre)
- Go tests (`Scripts/check_go_tests.sh`, pre)
- Go coverage self-test (`Scripts/test_check_coverage.sh`, pre)
- Go coverage (`Scripts/check_coverage.sh`, pre)
- Go tool helper self-test (`Scripts/test_lib_go_tool.sh`, pre)
- Go test duplication self-test (`Scripts/test_check_test_dupl.sh`, pre)
- Go test duplication (`Scripts/check_test_dupl.sh`, pre)
- Go file length self-test (`Scripts/test_check_file_length.sh`, pre)
- Go file length (`Scripts/check_file_length.sh`, pre)
- Go vulnerabilities self-test (`Scripts/test_check_govulncheck.sh`, pre)
- Go vulnerabilities (`Scripts/check_govulncheck.sh`, pre)
- Go dead code self-test (`Scripts/test_check_deadcode.sh`, pre)
- Go dead code (`Scripts/check_deadcode.sh`, pre)
- lint-coverage self-test (`Scripts/test_check_lint_coverage.sh`, pre)
- lint coverage (`Scripts/check_lint_coverage.sh`, post)
- npm-audit self-test (`Scripts/test_npm_audit_check.sh`, pre)
- npm audit (`Scripts/npm_audit_check.sh`, pre)
- manifest-covers-site self-test (`Scripts/test_required_pages_covers_site_selftest.sh`, pre)
- manifest covers site (`Scripts/test_required_pages_covers_site.sh`, post)
- quality trigger scope (`Scripts/test_quality_trigger_scope.sh`, pre)
- quality runner pins (`Scripts/test_quality_runner_pins.sh`, pre)
- stray tracked files (`Scripts/test_no_stray_tracked_files.sh`, pre)
- quality-report render (`Scripts/test_render_quality_report.sh`, pre)
- quality-run summary (`Scripts/test_render_quality_summary.sh`, pre)
- gate-failure summary (`Scripts/test_summarize_gate_failure.sh`, pre)
- sfl drives from the order file (`Scripts/test_sfl_drives_from_order_file.sh`, pre)
- step table (`Scripts/test_render_step_table.sh`, pre)
- FBP commit-message block (`Scripts/test_fbp_commit_message.sh`, pre)
- FBP build-site page count (`Scripts/test_fbp_build_pagecount.sh`, pre)
- FBP aborted run (`Scripts/test_fbp_aborted.sh`, pre)
- FBP abort exit (`Scripts/test_fbp_abort_exit.sh`, pre)
- privacy-posture self-test (`Scripts/test_check_privacy_posture.sh`, pre)
- privacy posture (`Scripts/check_privacy_posture.sh`, post)
- repository-links self-test (`Scripts/test_check_repo_links.sh`, pre)
- repository links (`Scripts/check_repo_links.sh`, post)
- community-files self-test (`Scripts/test_check_community_files.sh`, pre)
- community files (`Scripts/check_community_files.sh`, pre)
- exit-trap completion self-test (`Scripts/test_check_exit_trap_completion.sh`, pre)
- exit-trap completion (`Scripts/check_exit_trap_completion.sh`, pre)
- exit-trap completion behaviour (`Scripts/test_exit_trap_completion_behaviour.sh`, pre)
- pipe into grep -q self-test (`Scripts/test_check_pipe_grep_q.sh`, pre)
- pipe into grep -q (`Scripts/check_pipe_grep_q.sh`, pre)
- markdown-links self-test (`Scripts/test_check_markdown_links.sh`, pre)
- markdown links (`Scripts/check_markdown_links.sh`, pre)
- script references self-test (`Scripts/test_check_script_references.sh`, pre)
- script references (`Scripts/check_script_references.sh`, pre)
- Node pin self-test (`Scripts/test_node_pin.sh`, pre)
- Node pin gate self-test (`Scripts/test_check_node_pin.sh`, pre)
- Node pin (`Scripts/check_node_pin.sh`, pre)
- Go toolchain pin self-test (`Scripts/test_go_toolchain.sh`, pre)
- build-site self-test (`Scripts/test_build_site.sh`, pre)
- starter page build self-test (`Scripts/test_build_starter_page.sh`, pre)
- starter page links self-test (`Scripts/test_check_starter_links.sh`, pre)
- starter page gates self-test (`Scripts/test_starter_page_gates.sh`, pre)
- workflow node pin (`Scripts/test_workflow_node_pin.sh`, pre)
- dependabot config (`Scripts/test_dependabot_config.sh`, pre)
- dependabot merge policy self-test (`Scripts/test_dependabot_merge_policy.sh`, pre)
- dependabot pull-request comment self-test (`Scripts/test_dependabot_pr_comment.sh`, pre)
- dependabot merge policy workflow pin (`Scripts/test_dependabot_merge_policy_workflow.sh`, pre)
- npm lockfile sync self-test (`Scripts/test_check_npm_lock_sync.sh`, pre)
- npm lockfile sync (`Scripts/check_npm_lock_sync.sh`, pre)
- workflow-triggers self-test (`Scripts/test_check_workflow_triggers.sh`, pre)
- workflow triggers (`Scripts/check_workflow_triggers.sh`, pre)
- DCO sign-off self-test (`Scripts/test_check_dco.sh`, pre)
- metrics workflow (`Scripts/test_metrics_workflow.sh`, pre)
- auto-update workflow (`Scripts/test_auto_update_workflow.sh`, pre)
- starter page workflow (`Scripts/test_starter_page_workflow.sh`, pre)
- vulncheck workflow (`Scripts/test_vulncheck_workflow.sh`, pre)
- dispatch preview self-test (`Scripts/test_dispatch_preview.sh`, pre)
- preview workflow (`Scripts/test_preview_workflow.sh`, pre)
- parallel mutants library self-test (`Scripts/test_lib_parallel_mutants.sh`, pre)
- browser gate self-test (`Scripts/test_gate_browser.sh`, pre)
- browser gate process self-test (`Scripts/test_gate_browser_process.sh`, pre)
- browser gate (`Scripts/gate_browser.sh`, post)
- browser gate (fixture site) self-test (`Scripts/test_gate_browser_fixture.sh`, pre)
- browser gate (fixture site) (`Scripts/gate_browser_fixture.sh`, post)
- browser gate baseline choice self-test (`Scripts/test_gate_browser_baseline.sh`, pre)
- browser gate (TBD tables) self-test (`Scripts/test_gate_browser_tbd_tables.sh`, pre)
- browser gate (default TBD fixture) self-test (`Scripts/test_gate_browser_fixture_default.sh`, pre)
- browser gate (default TBD fixture) (`Scripts/gate_browser_fixture_default.sh`, post)
- browser gate inputs self-test (`Scripts/test_gate_inputs.sh`, pre)
- browser gate selection self-test (`Scripts/test_gate_select.sh`, pre)
- browser gate skip self-test (`Scripts/test_sfl_gate_skip.sh`, pre)
- live check self-test (`Scripts/test_live_check.sh`, pre)
- release plan self-test (`Scripts/test_release_plan.sh`, pre)
- release quality self-test (`Scripts/test_release_quality.sh`, pre)
- release publish self-test (`Scripts/test_release_publish.sh`, pre)
- release pins self-test (`Scripts/test_release_pins.sh`, pre)
- release report self-test (`Scripts/test_release_report.sh`, pre)
- release precheck self-test (`Scripts/test_release_precheck.sh`, pre)
- release check self-test (`Scripts/test_release_check.sh`, pre)
- release resume self-test (`Scripts/test_release_resume.sh`, pre)
- release token expiry self-test (`Scripts/test_release_token_expiry.sh`, pre)
- token expiry probe self-test (`Scripts/test_probe_token_expiry.sh`, pre)
- release verify pin self-test (`Scripts/test_release_verify_pin.sh`, pre)
- release verify install self-test (`Scripts/test_release_verify_install.sh`, pre)
- release agent proofs self-test (`Scripts/test_release_agent_proofs.sh`, pre)
- release metrics self-test (`Scripts/test_release_metrics.sh`, pre)
- release workflow (`Scripts/test_release_workflow.sh`, pre)
- release removed names (`Scripts/test_release_removed_names.sh`, pre)
- quality summary first (`Scripts/test_quality_summary_first.sh`, pre)
- quality jobs pin (`Scripts/test_quality_jobs.sh`, pre)
- merge quality report self-test (`Scripts/test_merge_quality_report.sh`, pre)
- sfl self-test skip self-test (`Scripts/test_sfl_selftest_skip.sh`, pre)
- self-tests failure issue self-test (`Scripts/test_selftests_failure_issue.sh`, pre)
- self-tests superseded self-test (`Scripts/test_selftests_superseded.sh`, pre)
- report dispatch self-test (`Scripts/test_report_dispatch.sh`, pre)
- step summary isolation (`Scripts/test_step_summary_isolation.sh`, pre)
- git sandbox isolation self-test (`Scripts/test_git_sandbox_isolation.sh`, pre)
- git sandbox isolation scope self-test (`Scripts/test_git_sandbox_isolation_scope.sh`, pre)
- git sandbox guard self-test (`Scripts/test_git_sandbox_guard.sh`, pre)
- static block self-test (`Scripts/test_sfl_static_block.sh`, pre)
- commit messages self-test (`Scripts/test_check_commit_messages.sh`, pre)
<!-- gate-list:end -->

## Adding a number or a term to the pages

When a page shows a new figure (a column, a row) or a new term, add an entry for
it to `internal/dictionary/dictionary.yml`: its name, kind, definition and where
it comes from (see [The dictionary](docs/data-files.md#the-dictionary-internaldictionarydictionaryyml)).
You need not remember it: `go test ./internal/dictionary` fails with the name
of the missing entry, and with the name of an entry that no page shows any more.
The Dictionary page and the legend's links to it are generated from the file.

## Reporting a vulnerability

Never in a public issue or pull request: report it privately, as
[SECURITY.md](SECURITY.md) describes.

## Licence of contributions

forsgren is licensed under the European Union Public Licence v. 1.2
(EUPL-1.2), see [LICENSE](LICENSE). Contributions are accepted under the
same licence: inbound = outbound. There is no Contributor Licence Agreement
(CLA).

## Developer Certificate of Origin

Instead of a CLA, every contribution is made under the Developer
Certificate of Origin (DCO) 1.1, from <https://developercertificate.org>:

```
Developer Certificate of Origin
Version 1.1

Copyright (C) 2004, 2006 The Linux Foundation and its contributors.

Everyone is permitted to copy and distribute verbatim copies of this
license document, but changing it is not allowed.


Developer's Certificate of Origin 1.1

By making a contribution to this project, I certify that:

(a) The contribution was created in whole or in part by me and I
    have the right to submit it under the open source license
    indicated in the file; or

(b) The contribution is based upon previous work that, to the best
    of my knowledge, is covered under an appropriate open source
    license and I have the right under that license to submit that
    work with modifications, whether created in whole or in part
    by me, under the same open source license (unless I am
    permitted to submit under a different license), as indicated
    in the file; or

(c) The contribution was provided directly to me by some other
    person who certified (a), (b) or (c) and I have not modified
    it.

(d) I understand and agree that this project and the contribution
    are public and that a record of the contribution (including all
    personal information I submit with it, including my sign-off) is
    maintained indefinitely and may be redistributed consistent with
    this project or the open source license(s) involved.
```

You certify this, as a person, by adding a `Signed-off-by` line to every
commit, with your real name and an email address you can be reached at:

```
Signed-off-by: Name <email>
```

`git commit -s` adds that line for you, from your `user.name` and
`user.email`. `./FBP.sh` signs off for you: every commit it makes, the
`*** RED ****` one included, ends in that line as its last paragraph. A pull request with a commit that is not signed off is not
merged until it is.

### What the DCO check enforces

Every pull request, and every push to `main`, runs the **DCO** workflow
(`.github/workflows/dco.yml`). It is red, naming the commit, when any
commit it checks (every commit of the pull request, or every commit the
push brings to `main`; commits of an earlier push are not checked again):

- has no `Signed-off-by: Name <email>` line as a trailer: the line must
  stand whole, in the last paragraph of the commit message (where
  `git commit -s` puts it). A `Signed-off-by` in the body text, in the
  middle of a line, or as the subject line does not count;
- is signed off with an email that is not the commit's author email
  (compared without case). Each author signs off their own commits;
- has no author email at all.

One pair of addresses counts as the same signer: a commit whose author
email is `49699333+dependabot[bot]@users.noreply.github.com` (how GitHub
records a Dependabot pull request it squash-merges) and whose trailer is
exactly `Signed-off-by: dependabot[bot] <support@github.com>` (Dependabot's
own sign-off). Either half with anything else is held to the rule above.

Merge commits are held to the same rule (`git merge --signoff`).

Commits by a registered automation identity are exempt, and carry no
sign-off: see [Automation identities](#automation-identities) below. Your
own commit is held to the rule wherever it lands, in a bot's pull request
and in a push by an automation identity too.

A pull request merged with GitHub's merge button (a Dependabot pull request,
say) is judged once, by its own DCO run, not again on the push to `main`:
the push check asks GitHub which pull requests each pushed commit belongs
to, and a commit of a merged pull request of this repository whose DCO run
succeeded is not judged again, and the merge commit GitHub made for it
(committed by GitHub, verified, its second parent that pull request's head)
is exempt; the output of the run names each. Every other pushed commit is
held to the rule: a direct push, a commit of a pull request whose DCO run
failed, a squash or rebase commit, a merge commit made any other way. A
failed lookup is red, never a pass. To fix a red check, sign the
commits off and force-push the branch: `git commit --amend -s` for the
last commit, `git rebase --signoff main` for all of them.

### Automation identities

The sign-off is a person's declaration: the Developer Certificate of Origin
says "I certify". Some commits here are not made by a person. A dependency
update service opens pull requests, and the maintainer's coding agent
commits under its own account, the bot account of a GitHub App. Such an
automation identity can declare nothing, and a person's sign-off written on
its commit would claim a certification nobody gave.

So the two kinds of contribution are held to different rules:

- **A person's commit** needs a valid `Signed-off-by` from its author,
  always, whoever pushes it and wherever it lands. Nothing below relaxes
  that.
- **A registered automation identity's commit** carries **no**
  `Signed-off-by` and is exempt from the check, which names it as exempt.
  This is an explicit exemption from the sign-off. It is not a
  certification by the identity, and it says nothing about who answers for
  the change: the maintainer who runs the identity and accepts its work
  does.

Which identities are registered is in
[.github/dco-exempt-identities.conf](.github/dco-exempt-identities.conf),
one per line, by GitHub's numeric account id and its login (the login can
be registered again by someone else, the id cannot; both must match). Only
a GitHub App's bot account can be listed.

Being listed is not enough, because a commit's author name and email are
text its maker chooses: anyone can write a listed identity's address into a
commit, and GitHub then even shows that commit under the identity's
account. The check therefore exempts a commit only when all of these hold:

- its author is a listed identity (the noreply address GitHub gives that
  account, `<id>+<login>@users.noreply.github.com`);
- GitHub itself authenticated that same account as the one that brought
  the commit: the account that **pushed** it to `main`. That is the push
  event's sender as GitHub reports it, which takes the GitHub App's own key
  and is nothing a commit can say about itself;
- in a pull request, the identity **opened** it (the pull request's opener
  as GitHub reports it, id and login both), GitHub links the commit to its
  account, and either the identity is **Dependabot**, or the commit carries
  **a signature GitHub made for that identity**.

A signature GitHub made for the identity means all of this, as GitHub's
GraphQL API reports the commit: the signature is valid (`isValid`, state
`VALID`), GitHub made it (`wasSignedByGitHub`, the signer being `web-flow`,
GitHub's signing account, by login and id), and GitHub linked the commit's
author to the listed account, login and id. GitHub signs a commit for a
GitHub App's bot only when the App creates it through the API with its own
installation token and no author, committer or signature of its own
choosing. A commit the identity makes in a checkout and pushes with the
same token is unsigned, and is held to the rule a person's commit is.
GitHub's "Verified" mark alone is not enough: a person's own key verifies
too, and GitHub signs every person's edit on its website, so the check asks
who made the signature and for whom. On its own direct pushes to `main` a
registered identity needs no signature.

Everything else fails closed, and the check is red:

- a commit that names a listed identity as its author but was pushed by
  someone else, or sits in a pull request someone else opened: an
  impersonation, red whether it is signed off or not;
- a listed identity's commit in a pull request, even one that identity
  opened, without a signature GitHub made for it (unsigned, signed with
  another key, or signed by GitHub for another author), unless the identity
  is Dependabot;
- a commit by a bot account that is not listed, signed off or not;
- a listed identity's own commit that carries a `Signed-off-by`. One line
  is left alone: `Signed-off-by: dependabot[bot] <support@github.com>`,
  which GitHub's dependency update service writes on its own commits and
  nobody here controls;
- a list with a line the check cannot read.

One thing the check cannot see is who pushed a commit into the branch of a
pull request. Only Dependabot and people with write access to this
repository can push to the branch of a pull request Dependabot opened.

The list is protected in three ways. The check never reads it from the
change it judges: a pull request is judged with the list of its base
commit, and a push with the list as it was before that push, so a change
cannot register its own author, and a change to the list counts from the
next push on. The files that decide this (the list, the check's scripts and
the workflow) have the maintainer as their owner in
[.github/CODEOWNERS](.github/CODEOWNERS). And who may change them is who
may push to `main`. That is a setting of the repository, not a file, and
the maintainer's to keep: a ruleset on `main` that lets only the maintainer
and the registered identities push, and that asks a code owner's review for
a pull request.

Locally, `./FBP.sh` leaves the sign-off off when it commits under a listed
identity (the maintainer's agent runs it through `Scripts/fbp_agent.sh`),
and signs off for everyone else. That is a convenience only: it reads the
list and the git identity of the checkout, both of which anyone can
write. The DCO workflow is the authority. A person who commits under a
listed identity gets an unsigned commit that the workflow turns red.
