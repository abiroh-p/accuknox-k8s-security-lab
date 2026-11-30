# Architecture and engineering decisions

## Logical topology

```mermaid
flowchart TD
    B[Authorized browser] --> F[Private localhost port forwarding]
    subgraph K[Kind cluster: accuknox-lab]
        subgraph N[Namespace: dvwa-lab]
            S[DVWA Service: ClusterIP 80] -. selects .-> D[DVWA Deployment / Pod]
            D --> M[MariaDB Service: ClusterIP 3306]
            M --> P[MariaDB Deployment / Pod]
            C[MariaDB Secret] -. environment references .-> D
            C -. environment references .-> P
            P --> V[emptyDir database storage]
        end
    end
    F --> D
```

Port forwarding through `svc/dvwa` selects a backend Pod; forwarded traffic does not normally traverse the Service ClusterIP. DVWA uses the stable DNS name `mariadb` for database traffic.

## Components

| Component | Configuration | Rationale |
|---|---|---|
| Kind | Single control-plane node, API server bound to loopback | Lightweight disposable lab |
| Namespace | dvwa-lab | Logical organization |
| DVWA | One replica, HTTP port 80 | Intentionally vulnerable training application |
| MariaDB | One replica, Recreate, TCP 3306 | Simple disposable database |
| Services | ClusterIP, named target ports | Stable internal discovery |
| Secret | mariadb-secret, three keys | Avoid literal credentials in manifests |
| Storage | emptyDir at /var/lib/mysql | Disposable synthetic data |
| Probes | Startup and readiness on both workloads | Initialization and traffic readiness |

## Resource allocation

| Workload | CPU request / limit | Memory request / limit |
|---|---|---|
| DVWA | 100m / 500m | 128Mi / 512Mi |
| MariaDB | 100m / 500m | 256Mi / 512Mi |

These exclude Kubernetes system workloads. DVWA probes check `/login.php`; they do not prove full database-backed functionality. MariaDB probes use `healthcheck.sh --connect --innodb_initialized`.

## Image identities

- DVWA: `ghcr.io/digininja/dvwa@sha256:61167ec23fbf861f7d96a7beb4be3612d043d48dbc6b239d4f90d7e8cdff8115`
- MariaDB: `docker.io/library/mariadb@sha256:aed943ea1f5904cc600bc1459fb25fe09b1a4cf76b6c1ef9a65af57a8b9f1738`

These are recorded runtime identities, now used in the local manifests. Server-side validation passed. Both digest-pinned images were successfully deployed in a fresh validation cluster, and their runtime image identities matched the original deployment.

## Threat model and boundaries

Only authorized users should access the disposable lab. Port forwarding stays private; neither Service is externally published. Automatic ServiceAccount token mounting is disabled. Database Secrets still require appropriate access controls and encryption-at-rest configuration in real deployments. Namespace and ClusterIP are not network access controls. No NetworkPolicy or runtime enforcement was configured. The application-level findings require application-level remediation; Kubernetes controls complement rather than replace it.

Production improvements would include supported non-root security contexts, least privilege, enforced network segmentation, secure secret management, supported password hashing, monitoring and persistent database storage where required. These were not implemented or tested in this training environment.

## Validation

The node and both deployments were ready, EndpointSlices matched Pod IP addresses, and database connectivity and four application tables were verified. Previous termination reason Unknown and exit code 255 were observed for both Pods; the cause is unresolved. Database data survives container restart within a Pod but not Pod replacement. Preserve the existing deployment until evidence and rehearsal are complete.
