# espec rules: Ticket status

One topic of the espec rules. The core rules and the index of every topic are in
[`espec/AGENTS.md`](../AGENTS.md): read that file first.

## Ticket status

`.espec.yaml` says where a change stands in the repository. The status of the ticket says it on the
board, and the commands keep it there: each one moves the ticket when it changes where the work
stands. It makes the move on its own, with no question asked, through the tool that reaches the
ticket system (the Atlassian MCP server for Jira, a GitHub or Azure DevOps MCP server, the `gh` or
`az boards` command line), when `tickets.move` in `config.yaml` says `enabled`. A new project starts
with `disabled`: every command prints the move for a person to make, until the team has mapped its
board under `tickets.columns` and turned the moves on. A `config.yaml` with no `tickets.move` line,
from before the setting existed, means `enabled`.

| Command | When | The ticket moves to | Its name is under `tickets.columns` |
|---------|------|---------------------|----------------------------|
| `/espec:feature-definition` | The ticket holds the definition and a readiness line still fails | Draft | `feature-definition.draft` |
| | Analytics is the only line that fails | Waiting for analytics | `feature-definition.waiting_for_analytics` |
| | Every readiness line passes | Ready for tech proposal | `feature-definition.ready` |
| `/espec:inspect-feature-definition` | Its verdict is Ready for tech proposal | Ready for tech proposal | `feature-definition.ready` |
| | Its verdict is Draft and the ticket says Ready for tech proposal | Draft, or Waiting for analytics when Analytics is the only line that fails | The two above |
| `/espec:assess` | It starts | In technical assessment | `assess.started` |
| | Its outcome is Further discovery required | Further discovery required | `assess.further_discovery` |
| | Its outcome is Ready for tech proposal | Assessed, ready for tech proposal | `assess.ready` |
| `/espec:tech-proposal` | The proposal, the specs and the tasks are written | Tech proposal in review | `tech-proposal.written` |
| `/espec:implementation` | The gate passes and the first task starts | In progress | `implementation.started` |
| | Every task is checked and the acceptance request says where the result can be tried today | Ready for acceptance | `implementation.done` |
| `/espec:archive` | It records an acceptance and the ticket is not there yet | Accepted / Ready for release | `archive.accepted` |
| | The change is archived | Done / Released | `archive.done` |

`/espec:inspect-tech-proposal`, `/espec:review`, `/espec:design-context`, `/espec:baseline` and
`/espec:archive-clean` move nothing. Accepting is the accepter's decision: they may move the ticket
to Accepted / Ready for release themselves when they answer, and `/espec:archive` moves it only after it has
recorded who accepted. The ticket of the Analytics team is theirs: no command moves it. A flag
removal ticket is created and left where the board puts a new ticket.

- **Your board, your columns.** `tickets.board` in `config.yaml` names the board the flow is mapped
  on. The table shows the names espec uses. A board that calls a column something else says so
  under `tickets.columns`, per command: keep the keys, change the names. Two statuses can share a
  column: give both the same name, and the second move finds the ticket already there. A key left
  out keeps the espec name. An empty name means the board has no place for that status, and that
  move is skipped. Only the board is renamed: documents, reports and `.espec.yaml` keep the espec names.
- **What a move is.** In Jira, a transition of the issue to the workflow status of that name: on
  most boards a column and its status share one. A name that is no status of the issue is looked
  up as a column of `tickets.board`, when the tool can read the board, and the ticket moves to the
  status in it; a column that holds several statuses is never guessed between, so write the status.
  In GitHub Issues, the Status of the project in `tickets.board`, and without a project a label of
  that name, which replaces the label of the status before; Done / Released also closes the issue. In Azure
  Boards, the State, and a tag when the name is not a State of the work item type.
- **One move, said out loud.** Read the status of the ticket first. Make the one move the table
  names for what just happened, and report it on the last line before the usage line:
  `Ticket: BILL-142 moved from Draft to Ready for tech proposal`. A ticket that is already there is
  left alone, and the line says so.
- **The status follows the text.** `/espec:feature-definition` moves a ticket only once its
  description holds the definition the command checked: it was imported from there unchanged, or
  written there on the user's yes. `/espec:implementation` moves to Ready for acceptance only when
  the acceptance request names somewhere the accepter can try the result today. When that is after
  the merge, the ticket stays In progress and the move is printed with the request.
- **Forward, or among its own.** A command moves a ticket forward along the table, or between the
  statuses of its own rows. It never pulls a ticket back from a status a later command set, and it
  never moves a ticket out of a status the table does not name (Blocked, On hold, Won't do): it
  says where the ticket is and leaves it. One move goes back on purpose: whichever command sets an
  approved proposal back to In review takes the ticket back to Tech proposal in review.
- **No route, no guess.** When the ticket offers no transition to that status from where it is, or
  the transition asks for a field nobody gave, name the transitions it does offer and stop. Never
  pick the nearest column, never go through statuses the work has not been through, never create a
  status, a column or a label that is not in `tickets.columns`.
- **Nothing else changes.** A move changes the status and nothing more: not the description, not
  the assignee, not a comment. The read-only commands stay read-only in everything else, and a
  description or a comment is still written to a ticket only on the user's yes.
- **When it cannot.** `tickets.move: disabled`, no tool that reaches the ticket, a pasted text with
  no ticket, a change whose `.espec.yaml` names none: the command prints the move for a person to
  make, `Ticket: move BILL-142 to Ready for tech proposal`. A move that fails never fails the
  command: the files, the report and the outcome stand, and the last line says why the ticket did
  not move.
- **Bugs, lanes and cancelled changes.** A bug and the small lane use the same rows: a row whose
  command does not run is skipped. In the urgent lane the fix is merged before the paper: the record
  `/espec:tech-proposal` writes moves nothing, and `/espec:archive` closes the ticket as above. A
  cancelled change moves nothing: closing a ticket as not done is a person's decision.
