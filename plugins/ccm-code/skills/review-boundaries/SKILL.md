---
name: review-boundaries
description: "Perform a defensive application security review or threat model for a proposed change, including authentication, access boundaries and personal data."
---

Establish the change, assets, principals and trust boundaries. Trace a sensitive read, write and
export from input through authorization and storage to logs, browser output and caches. Include
background jobs and tenant context. Use synthetic data for tests.

Check authentication separately from resource ownership and field authorization. For sessions and
tokens examine audience, expiry, rotation, revocation and storage. Confirm data minimization,
deletion propagation, retention and safe error output. Identify project-specific controls for
untrusted data and privileged operations.

For each substantiated concern, state the affected boundary, precondition, impact, file location,
minimal remediation and a safe negative regression test. Separate confirmed issues from missing
evidence and general hardening. A static review cannot attest to production configuration or
compliance.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [api auth](references/api-auth.md)
- [data privacy](references/data-privacy.md)
- [security review](references/security-review.md)
- [threat modeling](references/threat-modeling.md)
