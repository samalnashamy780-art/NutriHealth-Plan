# MariaDB database notes

Use the existing XAMPP MariaDB 10.4.32 instance for local development; no server upgrade is planned. Laravel migrations are the source of truth for creating and changing the application schema. Do not execute the supplied SQL file directly as the application setup path.

MariaDB still parses and enforces the SQL and constraints emitted by Laravel migrations. The supplied `nutrition_platform_schema_v1_9_final.sql` includes two `JSON_SCHEMA_VALID` checks and three `REGEXP_LIKE` checks, which are unavailable in MariaDB 10.4.32. Implement the JSON shape rules in Laravel request/domain validation; Eloquent is the ORM/persistence layer and does not replace validation. Adapt the case-sensitive regex checks to MariaDB 10.4-compatible SQL in the migrations.

The full Laravel migrations and their database/application validation tests have not been implemented yet. Confirm the cloud database engine and version before deployment. Never commit database credentials or real data.
