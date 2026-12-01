“Make checkout fast and reliable” sounds clear until the team has to test it.

For a food delivery app, I would write three separate requirements:

**Behavior:** A customer can place an order, see confirmation and track delivery.

**Quality goal:** For example, 99% of valid checkout attempts show confirmation within two seconds, measured over 30 days. That is an illustrative target. Product and engineering should agree on a real one.

**Failure behavior:** If payment succeeds but the response is lost, retrying the same checkout must not charge the customer twice. This is an outcome to test. Idempotency is one possible implementation mechanism, with details the design still needs to settle.

A service level indicator (SLI) is what we measure. A service level objective (SLO) is the target we set for that measurement.

Which would you clarify first: what counts as “confirmed,” the two-second clock, or how a retry should work?

RITRIX · @ritrrix
#SystemDesign #SoftwareArchitecture #EngineeringPractices
