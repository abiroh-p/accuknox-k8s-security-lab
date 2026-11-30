# Demonstration 1 — SQL Injection (CWE-89)

## 1. Objective
Investigate unsafe SQL query construction in DVWA and compare the Low and Impossible security implementations in a controlled Kubernetes laboratory.

## 2. Environment
- Platform: GitHub Codespaces; single-node Kind cluster `accuknox-lab` (Kubernetes v1.37.0).
- Namespace: `dvwa-lab`.
- Application: DVWA; Apache and PHP 8.5.12.
- Database: MariaDB 10.11.20, accessed through `mariadb:3306`.
- Access: private port forwarding; synthetic training data only.

## 3. Root cause and source analysis
The Low implementation (`vulnerabilities/sqli/source/low.php`) reads the `id` request parameter and interpolates it directly into a SQL statement. The application then executes the statement using `mysqli_query()`. This fails to maintain the boundary between untrusted data and SQL instructions. The result loop displays matching names without an explicit result limit.

The Impossible implementation (`vulnerabilities/sqli/source/impossible.php`) validates numeric input with `is_numeric()`, converts it with `intval()`, prepares a fixed SQL statement using PDO, and binds the identifier as `PDO::PARAM_INT`. It also includes a result limit and anti-CSRF token validation. Parameterization addresses the SQL injection root cause; CSRF validation and result limiting serve separate purposes.

## 4. Experimental procedure
1. Open the SQL Injection module at Low security.
2. Establish normal behavior using known synthetic user identifiers and a nonexistent identifier.
3. Observe the application's handling of malformed input.
4. Inspect the Low source and the resulting error.
5. Change to Impossible, confirm the active source file, and repeat the malformed-input check.

## 5. Observed results
| Test | Low | Impossible |
| --- | --- | --- |
| User ID 1 | admin admin | Not retested |
| User ID 2 | Gordon Brown | Not retested |
| User ID 9999 | No output | Not retested |
| Period | No output | Not retested |
| Malformed quotation character | Fatal SQL exception | Blank result; no visible SQL exception |

The Low response exposed `mysqli_sql_exception`, an internal filesystem path and a stack trace pointing to line 11 of `low.php`. The Impossible response is consistent with rejection by numeric validation before query execution.

## 6. Evidence
Suggested repository paths (presence in the repository has not yet been verified):
- `evidence/screenshots/01-sqli-baseline.png` — successful lookup.
- `evidence/screenshots/02-sqli-low-exception.png` — error response, if captured.
- `evidence/screenshots/03-sqli-impossible.png` — protected response, if captured.

## 7. Potential security impact
Unsafe SQL construction can compromise database confidentiality and integrity, depending on query behavior and database privileges. Detailed error disclosure (CWE-209) also reveals internal implementation information. Unauthorized retrieval or modification of records was not demonstrated.

## 8. Recommended remediation
- Use prepared statements and bound parameters for untrusted values.
- Enforce application-specific input validation and authorization.
- Restrict database account privileges.
- Return generic errors to clients and retain technical details in protected logs.

## 9. Kubernetes security perspective
ClusterIP Services, Kubernetes RBAC and workload isolation do not correct unsafe SQL construction. Runtime controls can complement application defenses but cannot replace parameterized queries. No runtime security enforcement product was tested in this experiment.

## 10. Limitations and conclusion
Source analysis and the observed exception establish unsafe query construction at Low security. The tested malformed input no longer produced a visible SQL exception at Impossible security. Legitimate lookup behavior at Impossible was not separately recorded, and this limited comparison is not an exhaustive security assessment.
