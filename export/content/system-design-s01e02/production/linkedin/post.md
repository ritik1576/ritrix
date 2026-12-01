A checkout requirement can pass an API test and still fail the customer.

“Return a successful response within two seconds” leaves several decisions open:

• Does confirmation mean payment accepted, order stored, or restaurant acceptance?
• Where does the clock start and stop: the server, or the customer's screen?
• Which attempts count in the measurement, and over what window?
• If payment succeeds but the response is lost, what must a retry do?

For a food delivery app, I would write three separate statements:

Behavior: the customer can submit an order and see its status.
Quality goal: define a confirmation-time threshold, a target proportion and a measurement window. Agree the values with product stakeholders.
Acceptance criterion: retrying the same checkout after a lost response must not create a second charge.

That last statement is a requirement. Idempotency keys are one implementation mechanism; choosing the key, its scope and retention still needs design work.

These distinctions make architecture decisions reviewable. A diagram cannot resolve a product question that the team has not answered.

Which ambiguity would you resolve first: confirmation semantics, retry behavior, or peak workload?

RITRIX
#SystemDesign #SoftwareArchitecture #BackendEngineering #EngineeringPractices
