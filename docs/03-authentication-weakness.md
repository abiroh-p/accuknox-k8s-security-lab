# Demonstration 3 — Authentication Weakness (CWE-307)

## 1. Objective
Investigate protections against repeated unsuccessful authentication attempts in DVWA, comparing the Low and Impossible implementations.

## 2. Environment
- Platform: GitHub Codespaces; Kind cluster `accuknox-lab` (Kubernetes v1.37.0).
- Namespace: `dvwa-lab`.
- Application: DVWA, Apache and PHP 8.5.12.
- Database: MariaDB 10.11.20.
- Access: private port forwarding; synthetic lab account only.

## 3. Root cause and source analysis
The Low implementation (`vulnerabilities/brute/source/low.php`) receives credentials through GET parameters, hashes the password using MD5, and verifies credentials using a directly constructed SQL query. Its failure branch displays a generic error, but the supplied source contains no explicit failed-attempt counter, response delay or account lockout.

The Impossible implementation (`vulnerabilities/brute/source/impossible.php`) uses POST, validates an anti-CSRF token and uses parameterized PDO queries. It stores failed-attempt counts and timestamps in the `users` table. It configures a threshold of three failed attempts, a 15-minute lockout window and a randomized failure delay of two to four seconds. Successful authentication resets the failure counter. The timestamp is updated after each processed attempt, which can extend the lockout window.

## 4. Experimental procedure
1. At Low security, submit known valid synthetic credentials and verify the welcome message.
2. Submit intentionally incorrect credentials and verify rejection.
3. Inspect the Low implementation for authentication controls.
4. Change to Impossible and inspect its source.
5. Perform a controlled unsuccessful authentication check and observe the response and approximate duration.

No automated password guessing was performed.

## 5. Observed results
| Test or control | Low | Impossible |
| --- | --- | --- |
| Valid credentials | Accepted; welcome message | Not recorded |
| Invalid credentials | Rejected | Rejected |
| Failure delay | No explicit delay in source; not timed | Approximately 3–4 seconds observed manually |
| Account protection warning | Not displayed in recorded failure | Displayed |
| Failed-attempt tracking | Absent in supplied source | Implemented in source |
| Temporary lockout | Absent in supplied source | Configured in source; runtime enforcement not tested |

The observed Impossible response duration is consistent with the configured randomized delay. The warning is shared by ordinary credential failures and locked-account failures, so it does not establish that a lockout occurred.

## 6. Evidence
Suggested repository paths (presence in the repository has not yet been verified):
- `evidence/screenshots/07-brute-low-failure.png` — invalid credentials rejected.
- `evidence/screenshots/08-brute-low-success.png` — valid credentials accepted.
- `evidence/screenshots/09-brute-impossible-failure.png` — protected failure response.

Redact credentials, session tokens and sensitive URL parameters before committing screenshots.

## 7. Potential security impact
Insufficient authentication attempt restrictions can increase the risk of unauthorized account access. Additional source-level weaknesses include MD5 password hashing, credentials in GET parameters at Low security, and unsafe SQL construction at Low security. No unauthorized account access was demonstrated.

## 8. Recommended remediation
- Implement adaptive rate limiting and concurrency-safe failed-attempt tracking.
- Use temporary lockout carefully to avoid denial of service against legitimate users.
- Use Argon2id or bcrypt for password storage and preserve passwords exactly as entered.
- Submit credentials using POST over HTTPS.
- Use parameterized queries, MFA and protected authentication monitoring.
- Avoid relying solely on blocking application-worker delays.

## 9. Kubernetes security perspective
Kubernetes RBAC governs Kubernetes API access, not DVWA user authentication. Network-level rate limiting can complement application controls, but account-specific enforcement requires identity-aware logic. No Kubernetes runtime security policy was tested in this experiment.

## 10. Limitations and conclusion
The experiment verified normal Low authentication behavior and observed a delayed, unsuccessful Impossible response. Failed-attempt tracking and lockout logic were confirmed through source inspection, not runtime lockout testing. The duration was estimated manually rather than benchmarked. Both implementations retain MD5 hashing; Impossible is a training security level, not a production security guarantee.
