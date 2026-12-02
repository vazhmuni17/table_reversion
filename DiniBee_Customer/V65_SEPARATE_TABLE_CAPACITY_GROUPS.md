# V65 separate table capacity groups
- Seat availability categories are normalized by exact table capacity and sorted ascending.
- Duplicate API rows for the same capacity are merged only with the same capacity.
- Different capacities are never combined: 2-seater, 4-seater and 10-seater remain separate cards.
- Totals are recalculated from the normalized categories.
- Requires backend V62 for existing restaurants whose old aggregate onboarding materialization created averaged capacities.
