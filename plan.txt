## How to build and use

### Prerequisites

- Docker
- Maven (for building the JAR locally)

### 1. Build the JAR

```bash
mvn clean package
```

### 2. Build the Docker image

```bash
docker build -t java-async-profiler-sample .
```

### 3. Run with docker-compose

```bash
docker compose up
```

The container will:
1. Start the Java demo application
2. Wait 2 seconds for it to initialize
3. Run async-profiler for the configured duration
4. Save the flamegraph to `./output/` on the host
5. Stop the Java application and exit

### 4. View the result

Open `./output/flamegraph.html` in a browser.

### Configuration

Edit environment variables in `docker-compose.yml` or override from CLI:

```bash
PROFILE_DURATION=60 PROFILE_OUTPUT=cpu-profile.html docker compose up
```

| Variable           | Default          | Description                                |
|--------------------|------------------|--------------------------------------------|
| `PROFILE_DURATION` | `30`             | Profiling duration in seconds              |
| `PROFILE_OUTPUT`   | `flamegraph.html`| Output file name                           |
| `PROFILE_EVENT`    | `cpu`            | Event type (cpu, alloc, lock, wall, cache-misses, etc.) |

### Notes

- `--privileged` is required in docker-compose.yml for async-profiler to attach to the JVM via perf_events
- The `./output` directory is mounted as a volume so the flamegraph is available on the host after the container exits
- To re-profile, just run `docker compose up` again — a new flamegraph will be generated (or overwrite the previous one if using the same output name)
