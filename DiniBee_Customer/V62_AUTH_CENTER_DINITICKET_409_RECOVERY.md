# V62 Auth Center + DiniTicket 409 Recovery

Customer app fixes:
- Login and Sign Up legal footer forced to full-width centered layout.
- Login social buttons changed to logo-only Google / Apple / Facebook model.
- Sign Up keeps the same logo-only social button model.
- Sign Up DiniBee brand block remains centered near the top.
- DiniTicket checkout now recovers an already-active persisted ticket on 409 instead of failing.
- DiniTicket payment creation now reuses an existing CREATED/PENDING/SUCCESS payment for the same ticket/gateway on 409 instead of showing `This bill already has a payment in progress`.
