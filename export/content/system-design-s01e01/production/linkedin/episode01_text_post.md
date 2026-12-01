# LinkedIn — Episode 01

**Selected format:** text post + one Engineering Whiteboard infographic

An architecture review for a food delivery app should not begin with “Redis or Postgres?”

Start by making the product constraints concrete:
• When is an order considered confirmed?
• How much checkout traffic might arrive at peak?
• How quickly should confirmation reach the customer?
• If payment times out, how will a retry avoid repeating the same charge?

A timeout does not tell a client whether the server completed the operation. Give retries a stable identity: Stripe's API documentation describes idempotency keys for safely repeating a request without performing the same operation twice.

Those answers shape order state, idempotency, capacity planning, and service boundaries. They also make later technology choices explainable.

Which would you clarify first: order confirmation, peak traffic, or payment retries?

#SystemDesign #SoftwareArchitecture #BackendEngineering #Engineering

**Discussion prompt:** Which would you clarify first: order confirmation, peak traffic, or payment retries?

**Research:**
- [Non-Abstract Large Scale Design Workbook](https://sre.google/static/pdf/nalsd-workbook-letter.pdf)
- [Definitions — AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/2024-06-27/framework/definitions.html)
- [Implementing SLOs — Site Reliability Workbook](https://sre.google/workbook/implementing-slos/)
- [Idempotent requests](https://docs.stripe.com/api/idempotent_requests)
