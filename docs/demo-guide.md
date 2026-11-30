# Live demonstration guide

## Preparation

Use the existing private Kind environment. Check that the forwarded port is Private, the database is initialized and screenshots are available as backup. Do not redeploy or reset the database just before presenting. Run `bash scripts/verify.sh` from the repository root and review the output. Do not show secret values or browser session tokens.

## Suggested presentation sequence (approximately 6–8 minutes)

| Segment | Suggested duration | Show |
|---|---|---|
| Architecture | 1 minute | Kind, namespace, two Deployments, ClusterIP Services |
| Infrastructure | 1 minute | Verification output and database tables |
| SQL injection | 1–2 minutes | Previously observed normal lookup, error evidence and secure comparison |
| Reflected XSS | 1–2 minutes | Harmless formatting comparison and output encoding |
| Authentication | 1–2 minutes | Failure evidence, approximate delay and lockout source logic |
| Conclusion | 30 seconds | Boundaries and limitations |

The duration is a suggested rehearsal target, not a confirmed assignment timing requirement.

## 1. Infrastructure narration

“I deployed DVWA and MariaDB in a single-node Kind cluster. Both workloads use internal Services, and browser access is through private port forwarding. The application receives database credentials through Secret references. Neither workload needs Kubernetes API access, so automatic token mounting is disabled.”

Show:

```bash
kubectl --context kind-accuknox-lab -n dvwa-lab get all
```

Explain why readiness, service discovery and database connectivity are different checks.

## 2. SQL injection comparison

Show the captured Low evidence: valid synthetic user lookup and a malformed input producing a database exception. Explain unsafe query interpolation. Show the Impossible comparison, which returned no output for the same malformed input. Explain validation and parameter binding. Do not claim unauthorized data retrieval; that was not demonstrated.

## 3. Reflected XSS comparison

Show the normal greeting and captured harmless HTML formatting results. At Low, formatting was interpreted; at Impossible, the same markup appeared literally. Explain `htmlspecialchars()` in the HTML text context. This establishes HTML injection behavior and output encoding, not actual JavaScript execution.

## 4. Authentication comparison

Show the Low success and failure screenshots and the Impossible failure screenshot. Explain the observed approximate 3–4 second response duration, configured 2–4 second delay, failed-attempt counter and 15-minute lockout policy. Actual lockout enforcement was not tested. The warning alone is not proof of lockout. The training implementation still uses MD5, so it is not production-grade.

## 5. Conclusion

“The three investigations show why infrastructure health and application security must be evaluated separately. Kubernetes isolation and runtime controls can reduce exposure and consequences, but secure queries, output encoding and authentication protections address the underlying application weaknesses.”

## Fallback and safety

If browser access fails, check the private port-forward process and run the verification script. Use genuine screenshots rather than fabricating live results. Do not expose DVWA publicly. Avoid logging or displaying credentials, session identifiers or CSRF tokens. Preserve the current cluster until the demonstration is complete. Cleanup removes the disposable database and cluster.
