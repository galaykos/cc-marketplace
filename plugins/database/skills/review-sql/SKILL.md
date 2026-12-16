---
name: review-sql
description: "Review or implement relational queries, indexes and migrations, including MariaDB and Galera compatibility."
---

Identify the engine and actual version from deployment configuration, connection metadata or the
container image. A MySQL-compatible driver alone cannot distinguish MariaDB. Capture row counts,
selectivity and existing indexes before suggesting a new one.

Check null semantics, outer-join filter placement, duplicate cardinality and a deterministic
tie-breaker for pagination. Match index order to equality, range and ordering predicates. Compare
plans on representative data. Remember that an analyzing plan can execute the query.

For a migration, bound locks and rewrite cost, check engine-specific online DDL support, and walk
both application versions through expand, resumable backfill, validation and cutover. Identify
rollback after new writes. For concurrent writers, test a conflicting interleaving and enforce the
invariant in the database. Review destructive changes separately before exercising them.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [mariadb best practices](references/mariadb-best-practices.md)
- [sql best practices](references/sql-best-practices.md)
- [galera](skills/mariadb-best-practices/references/galera.md)
