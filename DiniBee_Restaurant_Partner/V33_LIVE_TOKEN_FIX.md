# v33 Restaurant Partner Live Token Fix
- Reads server-authoritative `/dinitickets/live` snapshot.
- Newly generated customer WAITING token appears immediately as Current Token.
- CALLED/ARRIVED/SEATED ticket is preferred as Now Serving.
- Current token is displayed using the same `DT-N` format as the customer app.
- Existing ticket-list derivation remains as compatibility fallback for older backend versions.
