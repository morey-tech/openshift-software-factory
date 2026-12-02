# ${{ values.name }}

${{ values.description }}

## Getting Started

### Prerequisites

- Java 21+
- Maven 3.9+

### Running locally (dev mode)

```bash
mvn quarkus:dev
```

The application starts at http://localhost:8080.

| Endpoint | Description |
|---|---|
| `GET /hello` | Greeting endpoint |
| `GET /q/health` | Aggregated health check |
| `GET /q/health/live` | Liveness probe |
| `GET /q/health/ready` | Readiness probe |

### Building

```bash
mvn package -DskipTests
```

### Building the container image

```bash
podman build -f Containerfile -t ${{ values.name }}:latest .
```

Developer Hub creates a companion GitOps repository named `${{ values.name }}-gitops`. Its README describes how to pin a published container image by digest and register the Argo CD Application.

## Ownership

- **Owner**: ${{ values.owner }}
- **System**: ${{ values.system }}
