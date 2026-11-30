# Kubernetes Security Lab - DVWA

AccuKnox Solution Engineer Trainee practical assignment.

A disposable, private Kubernetes training environment running Damn Vulnerable Web Application (DVWA) and MariaDB. The project investigates three application security weaknesses and compares Low and Impossible security levels. It is not a production deployment.

## Architecture

Browser → private port forward → DVWA Pod → MariaDB ClusterIP Service → MariaDB Pod.

See [architecture and design decisions](docs/architecture.md).

## Prerequisites

Linux or a compatible development environment with Docker running, Kind, kubectl and OpenSSL. Bash is required. The original environment was GitHub Codespaces with two CPU cores; Kind v0.33.0 and Kubernetes v1.37.0 were used.

## Deploy on a fresh, disposable environment

From the repository root:

```bash
bash scripts/setup.sh
bash scripts/verify.sh
```

The setup script creates or reuses the named Kind cluster, creates the namespace and database Secret if absent, and deploys MariaDB followed by DVWA. Do not run setup against the existing demonstration cluster after changing image references: MariaDB Pod replacement destroys its ephemeral data.

In a separate terminal:

```bash
kubectl --context kind-accuknox-lab -n dvwa-lab port-forward --address 127.0.0.1 svc/dvwa 8080:80
```

Open `http://127.0.0.1:8080/setup.php` from the environment or use the private Codespaces forwarded URL. Keep port visibility Private. Initialize the database using Create / Reset Database only on a fresh instance; this action destroys existing training data. Log in using DVWA's documented default training credentials. Never use real credentials or expose this application publicly.

Run `bash scripts/verify.sh` again after initialization to inspect database tables. The script verifies infrastructure and database connectivity; it is not a comprehensive security test.

## Results

| Investigation | Observed Low behavior | Observed Impossible behavior | Limitations |
|---|---|---|---|
| SQL injection | Malformed input caused a SQL exception and stack trace | Same input returned a blank result without visible exception | Unauthorized data retrieval not demonstrated |
| Reflected XSS | Harmless HTML formatting interpreted | Formatting displayed literally | JavaScript execution not tested |
| Authentication weakness | Correct credentials accepted; incorrect credentials rejected | Incorrect credentials rejected with approximately 3–4 seconds response duration and protection warning | Actual lockout enforcement not tested; timing approximate |

Reports: [SQL injection](docs/01-sql-injection.md), [reflected XSS](docs/02-reflected-xss.md), [authentication](docs/03-authentication-weakness.md). See [demo guide](docs/demo-guide.md).

## Repository layout

- `cluster/`: Kind configuration
- `manifests/`: namespace, Deployments and Services
- `scripts/`: setup, verification and cleanup
- `docs/`: technical reports and demonstration guide
- `evidence/verification/`: runtime observations and image identities
- `evidence/screenshots/`: screenshots to be organized and reviewed before submission

## Validation and reproducibility

Both deployments were observed ready, Service endpoints matched Pod addresses, and the `dvwa` database contained `access_log`, `guestbook`, `security_log` and `users`. MariaDB reported version `10.11.20-MariaDB-ubu2204`. Verification ran successfully three times. Both Pods reported two previous restarts with reason Unknown and exit code 255; cause was not established.

Application image references were changed to recorded SHA-256 digests and passed server-side dry runs. These updated references have not been applied or pull-tested on a fresh cluster. All scripts passed Bash syntax checks; only verification was runtime-tested. The Kind node uses a version tag, not a digest. The existing cluster was deliberately preserved.

## Security boundaries and limitations

Services are ClusterIP and browser access is private. Neither application automatically mounts a ServiceAccount token. Database credentials are referenced from a Secret rather than committed in manifests. Namespace membership and ClusterIP do not enforce network isolation; no NetworkPolicies are configured. No runtime security product enforcement is claimed. MariaDB uses `emptyDir`, so Pod replacement or cluster deletion loses its data. DVWA remains intentionally vulnerable. Do not commit credentials, session tokens, or unredacted logs.

## Cleanup

After saving evidence and completing the demonstration, run `bash scripts/cleanup.sh`. Confirm only if you intend to delete the entire `accuknox-lab` cluster and its disposable data. Cleanup was syntax-validated and successfully runtime-tested against the temporary accuknox-validation cluster. The original accuknox-lab cluster was preserved.

## Reproducibility Validation

The deployment lifecycle was validated using a separate
temporary Kind cluster named `accuknox-validation`, while
preserving the original `accuknox-lab` cluster.

| Validation | Result |
|---|---|
| Fresh cluster provisioning | PASS |
| Digest-pinned image deployment | PASS |
| Runtime image digest consistency | PASS |
| MariaDB and DVWA readiness | PASS |
| Database initialization | PASS |
| Required database tables | PASS |
| Verification on both clusters | PASS |
| Temporary cluster cleanup | PASS |
| Original cluster preservation | PASS |

All three lifecycle scripts were syntax-validated and
runtime-tested.

Application images are pinned using SHA-256 digests.

The verification script explicitly checks for all four
required application database tables:

- access_log
- guestbook
- security_log
- users

Execution evidence is available in `evidence/verification/`.

### Validation limitations

- Fresh browser login was not explicitly recorded.
- Missing-table failure handling was not runtime-tested.
- The cause of the original container restarts remains unknown.
- The database uses ephemeral storage.
