# Security Notes

# Data Classification

| Dataset | Classification | Notes |
|----------|----------------|-------|
| Freddie Mac Single-Family Loan-Level Dataset, sample files | Internal | Free to download after registration, but the terms forbid re-posting the data or anything it can be recreated from. According to the user guide, loans carry a sequence number with randomly assigned digits, postal codes are cut to three digits, and there are no borrower names or contact details |

---

# Sensitive Information Review

- [x] No passwords committed: `check_phase.py 0` ran every pre-commit hook on every file, including detect private key and Detect secrets, all passed (11 December 2026)
- [x] No API keys committed: `check_phase.py 0` ran every pre-commit hook on every file, including detect private key and Detect secrets, all passed (11 December 2026)
- [x] No database credentials committed: `check_phase.py 0` ran every pre-commit hook on every file, including detect private key and Detect secrets, all passed (11 December 2026)
- [x] No access tokens committed: `check_phase.py 0` ran every pre-commit hook on every file, including detect private key and Detect secrets, all passed (11 December 2026)
- [x] No confidential client data committed: not applicable, no client data is used
- [x] Personally identifiable information (PII) reviewed: no direct identifiers according to the user guide, confirmed against the files on 11 December 2026: every postal code has three characters, every `loan_id` has the documented PYYQnXXXXXXX form, and no seller or servicer name contains an "@", a web address or seven or more digits in a row (0 failing rows; `outputs/pii_check.csv`)
- [x] Dataset anonymized where required: not required; the publisher removes direct identifiers

---

# Environment Configuration

- [x] No configuration file needed: the project reads no settings or credentials
- [x] Secrets loaded securely: not applicable, the project uses no credentials
- [x] Local environment tested: DuckDB connection test, 11 December 2026 (docs/phase_00_setup.md)

---

# Repository Security

- [x] `.gitignore` verified: raw and processed data and DuckDB database files are ignored; `git check-ignore` confirmed the database file on 11 December 2026
- [x] Raw data excluded where appropriate: the sample files are linked into `data/raw/` and ignored; only `SOURCE.txt` and `SHA256SUMS.txt` are committed
- [x] Processed data reviewed before commit: checked at each phase close; on 22 December 2026 every file in every commit was searched for loan IDs, and the one found, in an old notebook output, was removed from the history before publication
- [x] Large files handled appropriately: the pre-commit hook blocks files over 5 MB
- [x] License requirements reviewed: dataset terms recorded in PROJECT_INFO.md → Available Data and below

---

# Data Usage & Licensing

| Dataset | License / Usage Terms | Compliant |
|----------|-----------------------|-----------|
| Freddie Mac Single-Family Loan-Level Dataset | Personal or internal use; code and aggregated results may be published; no re-posting of the data or anything it can be recreated from | Yes: no data file is committed, and only aggregated results are published (PROJECT_INFO.md → Scope, Success Criteria) |

---

# Security Risks

| Risk | Potential Impact | Mitigation | Status |
|------|------------------|------------|--------|
| A processed file or the DuckDB database is committed | The dataset is republished, breaching its terms | `data/processed/*`, `*.duckdb` and `*.duckdb.wal` ignored; files staged by name; 5 MB hook | Controlled |
| Loan-level tables or scores saved to `outputs/`, the Tableau workbook or the project page | Loan-level data published, breaching the terms | Only aggregated tables go to `outputs/` and the workbook; checked at each phase close and before publication | Controlled: checked at each phase close and on 22 December 2026 |

---

# Final Security Checklist

- [x] Repository safe for publication: full-history scan for secrets and loan IDs passed on the published history (22 December 2026)
- [x] No sensitive files tracked by Git: full-history scan, 22 December 2026
- [x] Documentation reviewed
- [x] Dataset permissions confirmed: aggregated results and code only, under Freddie Mac's terms
- [x] Project ready for public release
