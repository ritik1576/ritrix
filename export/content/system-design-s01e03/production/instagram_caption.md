Will your food delivery app survive dinner rush?

Illustrative back-of-the-envelope math for capacity planning:
• 100,000 daily ordering users × 2 orders/day = 200,000 orders/day
• ~2.3 orders/sec average → ~12 orders/sec at 5x dinner peak (plus additional API requests)
• 200K × 2 KB = 400 MB/day (~150 GB/year) raw order data, before indexes, replicas, backups, and logs

Estimates guide capacity planning; load testing and monitoring reveal actual bottlenecks.

System Design — From Zero to Scale · Season 01 · Part 03
Next: Part 4 — Client-server fundamentals & API design.

Save this video and follow @ritrrix for Part 4.
RITRIX · @ritrrix

#SystemDesign #SoftwareArchitecture #BackendEngineering #CapacityPlanning #RITRIX
