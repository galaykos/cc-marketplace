#!/bin/bash
set -e
mkdir -p .cc-artifacts/taskmaster/specs
cat > .cc-artifacts/taskmaster/specs/2026-11-02-member-workshops.md <<'MD'
# Spec: member workshops

Detail: exact

## Goal

Members of the pottery studio book a workshop on the website. Today they e-mail the front desk.

## Decisions

- **Accounts.** A member signs up with an e-mail address and a password. On the sign-in page an
  address with no account shows "No account uses this address"; an account with the wrong password
  shows "That password is not right".
- **Signed in.** A member stays signed in for 20 minutes after their last request to the server.
- **Booking form.** Four pages: who is coming, experience with clay, health questions, card details.
  The browser holds the answers; "Book" on the fourth page sends them all and stores the booking.
- **Payment.** The server charges the card through the payment provider's HTTP API. When the provider
  does not answer within 5 seconds the server sends the charge again, up to three times, and after
  the third shows "Payment failed".
- **Price.** The early price, 80 euros, runs from 1 March to 31 March 2027. From then on it is 100 euros.
- **My bookings.** A table of the member's bookings, newest first: workshop, date, price paid.

## Approach

Server-rendered pages in the website's existing application, on its existing PostgreSQL database.

## Non-goals

Cancelling or moving a booking, refunds, vouchers, and any screen for studio staff.

## Success criteria

1. A visitor signs up and signs in, and a failed sign-in shows the message given under Accounts.
2. A signed-in member fills in the four pages and presses "Book": the booking is stored and the card
   is charged.
3. A booking made from 1 March to 31 March 2027 costs 80 euros, and a later one costs 100 euros.
4. A charge the provider does not answer is sent up to three times before "Payment failed" shows.
5. "My bookings" lists the member's bookings, newest first.

## Ambiguity ledger (final)

| # | Question | Status | Answer | Source |
| --- | --- | --- | --- | --- |
| 1 | Who books? | CLEAR | Members, signed in | user |
| 2 | When is the card charged? | CLEAR | On "Book" | user |
| 3 | What if the provider is slow? | CLEAR | Three tries, 5 seconds each | user |
| 4 | Until when is the early price? | CLEAR | 31 March 2027 | user |
MD
