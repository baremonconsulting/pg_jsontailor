# Licence-transition review checklist

**DO NOT MERGE. LICENCE UNCHANGED.** This document prepares a conditional review only. The existing PostgreSQL License as recorded in `LICENSE` remains in effect, together with all applicable file-level and third-party terms. This document grants no new rights and revokes none. It does not change licence, notices, package metadata, source code, CI or historical releases. Any eventual transition requires approved evidence and a separate, explicitly authorised implementation pull request.

## Review gates (all pending)

- [ ] Verify rights and contributor provenance for each file proposed to be in scope.
- [ ] Record all applicable third-party obligations, component boundaries and distribution requirements; resolve any incompatibility before proceeding.
- [ ] Approve the exact future scope and licence text, and verify attribution, artefacts and metadata in a separate implementation review.

## Repository-specific checks

- [ ] Distinguish generator implementation source from generated standalone SQL, including copied implementation logic, and from user-authored data and mapping specifications. Do not alter output permissions or make claims over user-authored material.
- [ ] Preserve `GENERATED_SQL_NOTICE` and its existing terms. Check the independently pinned legal-text hash and generator validation in `tools/verify_generated_sql_notice.py`; do not change the pinned text or assertions in this review.
- [ ] Check `LICENSE`, README, `pg_jsontailor.control`, export packaging, generated bundles, archive validation and release metadata together. Keep `archive/` and previously distributed output unchanged.
