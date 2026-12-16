---
name: check-contract
description: "Design, scaffold or review a REST, GraphQL or gRPC contract, reconcile OpenAPI drift, or integrate a versioned vendor API."
---

Start with one real caller. Compare what it sends, what the handler validates, what the serializer
returns and what the published schema promises. For an external API, pin the SDK and service version
from the project. Verify uncertain fields against that version's official docs or source.

- For REST, specify success, invalid input, missing permission, conflict and retry behavior. Check
  null versus absent, pagination stability under inserts, and whether a replayed write can duplicate
  a side effect. Bind idempotency keys to principal and payload.
- For GraphQL, bound query cost and batch resolvers per request and access scope. For protobuf,
  reserve deleted field numbers and names. Exercise an older client against the proposed response.
- For scaffolding, extend the project's route, validation, authorization, handler, serializer,
  schema and contract test together. For a review, show the smallest request and response that
  expose each mismatch, its consumer and the compatible migration path.
- Run the existing schema comparison or replay representative fixtures. Distinguish generated
  changes from behavioral differences. Keep examples free of real credentials.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [api design](references/api-design.md)
- [docs upkeep](references/docs-upkeep.md)
- [graphql grpc](references/graphql-grpc.md)
