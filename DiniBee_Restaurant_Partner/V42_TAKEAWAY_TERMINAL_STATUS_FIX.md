# v42 Takeaway terminal status fix

- Backend `COLLECTED` is the terminal takeaway state.
- Restaurant Partner now renders `COLLECTED` as `Completed`, so refresh/login does not regress a completed card to `Picked Up` and show the Complete button again.
- No mock status is introduced.
