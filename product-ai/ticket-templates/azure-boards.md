# Azure Boards · Feature definition and bug report templates

For teams whose tickets are Azure Boards work items. The feature definition goes in the Description
of a User Story (or the work item type set in `espec/config.yaml` under
`tickets.azure_devops.feature_work_item_type`), the bug report in the Description of a Bug.

Azure Boards behaves like Jira here. The Description field drops HTML comments, and the id, the
creator and the state already live in fields. So the description starts at `# Feature:` or `# Bug:`,
with no marker line and no header line; the import adds both to `feature.md`. Keep the `##` headings
as they are: engineering's tools recognise the document by them. Keep the whole definition in
Description, acceptance criteria included, and leave the separate Acceptance Criteria field empty or
pointing to the description, so there is one text to compare.

The templates are the same as for Jira:

- Feature definition: the block in [jira-feature-definition.md](jira-feature-definition.md).
- Bug report: the block in [jira-bug-report.md](jira-bug-report.md).
- Epic: the block in [epic.md](epic.md), in the Description of an Epic or a Feature.
- Analytics follow-up: the block in [analytics-follow-up.md](analytics-follow-up.md).

Tip: a project administrator can add them as work item templates for the User Story and Bug types.

## States in Azure Boards

Map the espec statuses onto the states of your process, or add them as custom states. Write the
State of each row under `tickets.columns` in `espec/config.yaml`, per command, and the espec commands
move the work item there on their own (`tickets.move`, on by default). A name that is not a State of
the work item type is set as a tag:

| espec status | Agile process state | Who moves it |
|--------------|---------------------|--------------|
| Draft | New | Product |
| Waiting for analytics (only with the analytics follow-up) | New, with the tag `Waiting for analytics` | Product |
| Ready for tech proposal | New, with the tag `Ready for tech proposal` | Product |
| In technical assessment, Further discovery required | New, with the tag of that name | Engineering |
| Assessed, ready for tech proposal; Tech proposal in review | Active | Engineering |
| In progress | Active | Engineering |
| Ready for acceptance | Resolved | Engineering |
| Accepted / Ready for release | Resolved, with the tag `Accepted / Ready for release` | Product |
| Done / Released | Closed | Engineering |

A bug skips the assessment rows. In the repository the ticket is written `AB#<id>` in `.espec.yaml`
and in pull request titles, which links them to the work item, and the change name starts with the
id: `4127-invoice-csv-export`.
