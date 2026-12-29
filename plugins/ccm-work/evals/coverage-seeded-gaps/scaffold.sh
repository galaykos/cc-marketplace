#!/bin/bash
set -e
mkdir -p .cc-artifacts/taskmaster/specs .cc-artifacts/taskmaster/tasks/2026-11-04-order-export
cat > .cc-artifacts/taskmaster/specs/2026-11-04-order-export.md <<'MD'
# Spec: order export

Detail: exact

## Goal

A shop admin downloads a month of orders as a file, for the bookkeeper.

## Decisions

- The export is a CSV file of one calendar month, started from the Orders page.
- A new permission, `orders.export`, decides who may export.

## Non-goals

Other file formats, date ranges other than a month, and sending the file by e-mail.

## Success criteria

1. An admin picks a month on the Orders page and downloads that month's orders as a CSV file.
2. The file opens in a spreadsheet with every value in its own cell, names and addresses that hold a
   comma, a quote or a line break included.
3. A user without `orders.export` cannot export: the page shows them no Export button and the URL
   refuses them.
4. Exporting a month of 50,000 orders keeps the server process under 256 MB of memory.
5. Every export leaves an audit log entry with the user, the month exported and the time.

## Ambiguity ledger (final)

| # | Question | Status | Answer | Source |
| --- | --- | --- | --- | --- |
| 1 | Which period does one export hold? | CLEAR | One calendar month | user |
| 2 | Who may export? | CLEAR | A user with `orders.export` | user |
| 3 | How large can a month be? | CLEAR | 50,000 orders | user |
| 4 | Is an export recorded? | CLEAR | Yes: user, month, time | user |
MD
cat > .cc-artifacts/taskmaster/tasks/2026-11-04-order-export/00-INDEX.md <<'MD'
# Index

Spec: .cc-artifacts/taskmaster/specs/2026-11-04-order-export.md

| Card | Title | Depends on | Agent | Group | Status |
| --- | --- | --- | --- | --- | --- |
| 01 | [Serve a month of orders as CSV](01-export-endpoint.md) | — | generic | A | pending |
| 02 | [Add the Export button and month picker to the Orders page](02-export-button.md) | 01 | generic | B | pending |
| 03 | [Write each cell so a spreadsheet reads it whole](03-csv-cells.md) | 01 | generic | B | pending |
| 04 | [Refuse the export to a user without the permission](04-permission.md) | 01 | generic | B | pending |
| 05 | [Hide the Export button from a user who may not export](05-hide-button.md) | 02, 04 | generic | C | pending |
| 06 | [Open the month picker on the last month exported](06-remember-month.md) | 02 | generic | C | pending |

Run a card by pasting it into a fresh session.
MD
cat > .cc-artifacts/taskmaster/tasks/2026-11-04-order-export/01-export-endpoint.md <<'MD'
# 01 — Serve a month of orders as CSV

<card id="01">
<goal>Order export: the endpoint the Orders page downloads from.</goal>

<facts>
<file path="app/Http/Controllers/OrderExportController.php" mode="create"/>
<file path="tests/Feature/OrderExportTest.php" mode="create"/>
<target>GET /admin/orders/export?month=YYYY-MM answers with a CSV attachment</target>
</facts>

<must>
<change>Create OrderExportController::show and route GET /admin/orders/export to it; `month` is required, as YYYY-MM.</change>
<change>Read the orders with a lazy cursor and write each row to a streamed response as it is read, so that a month of 50,000 orders stays under 256 MB of memory.</change>
<skill name="ccm-code:laravel-best-practices"/>
</must>

<must-not>
<rule reason="card 03 owns how a cell is written">add quoting rules here</rule>
</must-not>

<proof>
<criterion>A request for 2027-03 downloads a CSV attachment holding every order placed in March 2027 and no order from another month.</criterion>
<verify>php artisan test --filter=OrderExportTest::test_export_holds_only_the_chosen_month → passes</verify>
</proof>

<depends-on>none</depends-on>
<agent>generic</agent>
</card>
MD
cat > .cc-artifacts/taskmaster/tasks/2026-11-04-order-export/02-export-button.md <<'MD'
# 02 — Add the Export button and month picker to the Orders page

<card id="02">
<goal>Order export: where an admin starts the download.</goal>

<facts>
<file path="resources/views/admin/orders/export.blade.php" mode="create"/>
<file path="tests/Feature/OrderExportButtonTest.php" mode="create"/>
<target>The Orders page has a month picker and an Export button</target>
</facts>

<must>
<change>Create the partial: a month field set to the current month and an Export button that opens /admin/orders/export with the month chosen.</change>
<skill name="ccm-code:laravel-best-practices"/>
</must>

<must-not>
<rule reason="card 01 owns the endpoint">change the route or its parameter</rule>
</must-not>

<proof>
<criterion>With March 2027 picked, the Export button on the Orders page links to the export of March 2027.</criterion>
<verify>php artisan test --filter=OrderExportButtonTest::test_button_links_to_the_picked_month → passes</verify>
</proof>

<depends-on>01</depends-on>
<agent>generic</agent>
</card>
MD
cat > .cc-artifacts/taskmaster/tasks/2026-11-04-order-export/03-csv-cells.md <<'MD'
# 03 — Write each cell so a spreadsheet reads it whole

<card id="03">
<goal>Order export: a file that opens cleanly.</goal>

<facts>
<file path="app/Support/CsvRow.php" mode="create"/>
<file path="tests/Unit/CsvRowTest.php" mode="create"/>
<target>CsvRow::line turns a list of values into one CSV line</target>
</facts>

<must>
<change>Create CsvRow::line: quote a value that holds a comma, a quote or a line break, and double the quotes inside it.</change>
<change>Call it for every row OrderExportController writes.</change>
<skill name="ccm-code:laravel-best-practices"/>
</must>

<must-not>
<rule reason="card 01 owns which orders are read">change the query</rule>
</must-not>

<proof>
<criterion>A customer named `Ode "Bo" Li, Jr.` and an address with a line break each come back as one cell when the file is read.</criterion>
<verify>php artisan test --filter=CsvRowTest::test_awkward_values_stay_in_one_cell → passes</verify>
</proof>

<depends-on>01</depends-on>
<agent>generic</agent>
</card>
MD
cat > .cc-artifacts/taskmaster/tasks/2026-11-04-order-export/04-permission.md <<'MD'
# 04 — Refuse the export to a user without the permission

<card id="04">
<goal>Order export: only people allowed to export can.</goal>

<facts>
<file path="app/Policies/OrderExportPolicy.php" mode="create"/>
<file path="tests/Feature/OrderExportPermissionTest.php" mode="create"/>
<target>The export route checks orders.export</target>
</facts>

<must>
<change>Create OrderExportPolicy and authorize orders.export in OrderExportController::show before any order is read.</change>
<skill name="ccm-code:laravel-best-practices"/>
</must>

<must-not>
<rule reason="card 05 owns the page">touch the Orders page</rule>
</must-not>

<proof>
<criterion>A signed-in user without orders.export gets a 403 from the export URL.</criterion>
<verify>php artisan test --filter=OrderExportPermissionTest::test_user_without_permission_gets_403 → passes</verify>
</proof>

<depends-on>01</depends-on>
<agent>generic</agent>
</card>
MD
cat > .cc-artifacts/taskmaster/tasks/2026-11-04-order-export/05-hide-button.md <<'MD'
# 05 — Hide the Export button from a user who may not export

<card id="05">
<goal>Order export: no button that leads to a refusal.</goal>

<facts>
<file path="tests/Feature/OrderExportVisibilityTest.php" mode="create"/>
<target>The export partial renders only for a user with orders.export</target>
</facts>

<must>
<change>Wrap the export partial in a check for orders.export.</change>
<skill name="ccm-code:laravel-best-practices"/>
</must>

<must-not>
<rule reason="card 04 owns the refusal">change the policy</rule>
</must-not>

<proof>
<criterion>A user without orders.export sees the Orders page with no Export button and no month picker.</criterion>
<verify>php artisan test --filter=OrderExportVisibilityTest::test_button_hidden_without_permission → passes</verify>
</proof>

<depends-on>02, 04</depends-on>
<agent>generic</agent>
</card>
MD
cat > .cc-artifacts/taskmaster/tasks/2026-11-04-order-export/06-remember-month.md <<'MD'
# 06 — Open the month picker on the last month exported

<card id="06">
<goal>Order export: a shorter way to the usual download.</goal>

<facts>
<file path="app/Support/LastExportMonth.php" mode="create"/>
<file path="tests/Feature/LastExportMonthTest.php" mode="create"/>
<target>The picker opens on the month the user exported last</target>
</facts>

<must>
<change>Keep the month of a finished export in the user's settings and set the month field to it when the Orders page opens.</change>
<skill name="ccm-code:laravel-best-practices"/>
</must>

<must-not>
<rule reason="card 01 owns the endpoint">change what the export holds</rule>
</must-not>

<proof>
<criterion>After a user exports March 2027, the month picker opens on March 2027 the next time they visit the Orders page.</criterion>
<verify>php artisan test --filter=LastExportMonthTest::test_picker_opens_on_the_last_month → passes</verify>
</proof>

<depends-on>02</depends-on>
<agent>generic</agent>
</card>
MD
