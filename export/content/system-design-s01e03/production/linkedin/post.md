Back-of-the-envelope estimation guides capacity planning; load testing and monitoring reveal actual bottlenecks.

Using an illustrative food delivery assumption (100,000 daily ordering users placing 2 orders/day = 200,000 orders/day):
• Average order rate: ~2.3 orders/second
• Assumed 5x dinner-rush peak: ~12 orders/second (separate from total API requests like browsing, tracking, and retries)
• Raw order payload growth (2 KB/order): 400 MB/day (~150 GB/year), excluding indexes, replicas, backups, and logs

Stating assumptions and boundaries keeps capacity discussions grounded before choosing architecture.

RITRIX
