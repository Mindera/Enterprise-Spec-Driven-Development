# Code on GitLab, Bitbucket or Azure Repos

espec is Markdown files and a CLI in the repository, so it works wherever the repository is hosted.
`espec init` also installs a GitHub Actions workflow, issue templates and pull request templates,
which only GitHub reads. This guide says what to put in their place.

| | |
|---|---|
| Who | The developer who ran the [engineering setup](setup-engineering.md), with rights to edit the pipeline and the merge rules. Half an hour. |
| Needs | A project already set up with `espec init`. A pipeline runner with `bash`, `git` and the usual Unix tools. |
| Result | The same two checks GitHub runs, on every merge request: the formats, and the rule that main specs change only through an archive. |

The toolkit's own CI runs on GitHub. The pipelines below call the same two commands, which the
toolkit tests on Linux and macOS, but the pipeline files themselves were written from each host's
documentation and are not run by this repository: try yours on a test merge request before you
make it required.

## What changes, and what does not

| Piece | On GitHub | Elsewhere |
|---|---|---|
| The rules, templates, prompts and the CLI | `espec/`, `.github/prompts/`, `.claude/commands/` | The same files, in the same places. A coding assistant reads a prompt file from any path |
| The format check | `.github/workflows/espec-validate.yml` | A pipeline job that runs `bash espec/bin/espec validate` |
| Specs change through an archive, code travels with a change | The same workflow | The same job, running `bash espec/bin/espec pr-check --base <target branch>` |
| The description of a spec pull request | `.github/PULL_REQUEST_TEMPLATE/` | The host's own template folder, with the same text |
| Who must approve a change under `espec/` | `CODEOWNERS` and a required review | The host's own approval rule. A `CODEOWNERS` file at the repository root is read by GitLab and found by `espec doctor` |
| The ticket system | Jira, GitHub Issues or Azure Boards (`tickets.system`) | Jira or Azure Boards. Issues on GitLab or Bitbucket are not a ticket system espec reads: paste the definition |

`espec pr-check` needs the history of the target branch, so every pipeline below fetches it in
full. It reads the description of the merge request from a file, to find a line that starts with
`espec: no behaviour change`. Where the host does not hand the description to the pipeline, leave
`--body-file` out and keep `lanes.untracked_changes: warn` in `espec/config.yaml`: the check then
annotates and never fails on a description it cannot see.

## GitLab CI

In `.gitlab-ci.yml`:

```yaml
espec:
  image: ubuntu:24.04
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
  variables:
    GIT_DEPTH: 0
  before_script:
    - apt-get update -qq && apt-get install -y -qq git
  script:
    - bash espec/bin/espec validate
    - git fetch origin "$CI_MERGE_REQUEST_TARGET_BRANCH_NAME:refs/remotes/origin/$CI_MERGE_REQUEST_TARGET_BRANCH_NAME"
    - body=$(mktemp)
    - printf '%s\n' "$CI_MERGE_REQUEST_DESCRIPTION" > "$body"
    - bash espec/bin/espec pr-check --base "origin/$CI_MERGE_REQUEST_TARGET_BRANCH_NAME" --body-file "$body"
```

GitLab cuts `CI_MERGE_REQUEST_DESCRIPTION` when the description is long: put the
`espec: no behaviour change` line near the top. Copy the text of
`.github/PULL_REQUEST_TEMPLATE/espec-spec-change.md` to `.gitlab/merge_request_templates/`, and
turn on "Pipelines must succeed" in the merge request settings.

## Bitbucket Pipelines

In `bitbucket-pipelines.yml`:

```yaml
pipelines:
  pull-requests:
    '**':
      - step:
          name: espec
          clone:
            depth: full
          script:
            - bash espec/bin/espec validate
            - git fetch origin "$BITBUCKET_PR_DESTINATION_BRANCH:refs/remotes/origin/$BITBUCKET_PR_DESTINATION_BRANCH"
            - bash espec/bin/espec pr-check --base "origin/$BITBUCKET_PR_DESTINATION_BRANCH"
```

Bitbucket does not give a pipeline the description of the pull request, so this job runs without
`--body-file`. Set the default pull request description in the repository settings to the text of
the spec change template, and add the build as a merge check.

## Azure Pipelines

In `azure-pipelines.yml`, set as a build validation policy on the default branch:

```yaml
trigger: none
pool:
  vmImage: ubuntu-latest
steps:
  - checkout: self
    fetchDepth: 0
  - script: bash espec/bin/espec validate
    displayName: espec validate
  - script: bash espec/bin/espec pr-check --base "origin/${SYSTEM_PULLREQUEST_TARGETBRANCH#refs/heads/}"
    displayName: Specs change through an archive, code travels with a change
    condition: eq(variables['Build.Reason'], 'PullRequest')
```

A pipeline does not receive the description of the pull request either, so this runs without
`--body-file`. The pull request templates go in `.azuredevops/`. Azure Boards as the ticket system
is covered in the [engineering setup](setup-engineering.md#azure-devops).

## Reading the result

Both commands print one line per check and exit with 1 when one fails, which is what fails the job.

| Line | Means | Do |
|---|---|---|
| `espec/specs/ changed, but no change was archived` | A main spec was edited by hand, or moved | Put the behaviour change in a delta and run `/espec:archive`. A correction with no behaviour change goes through `/espec:archive-clean` |
| `this pull request changes code and touches no change under espec/changes/` | Code with no change folder and no `espec: no behaviour change` line | Add the change, or the line with its reason. See [Small and urgent changes](lanes.md) |
| `cannot compare HEAD with <ref>` | The target branch was not fetched with its history | Fetch it in full, as the pipelines above do |

After `espec update`, compare `.github/workflows/espec-validate.yml` with your pipeline: when the
workflow gains a step, your pipeline wants the same one.
