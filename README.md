# FlameGraph Demo for Java

This project demonstrates how to use **FlameGraphs** to profile Java applications using **async-profiler**.

## What is a FlameGraph?

A FlameGraph is a visualization of profiled software, showing which code paths are consuming the most resources (CPU, memory, etc.). Created by Brendan Gregg, flamegraphs make it easy to identify performance bottlenecks.

- **X-axis**: Represents the stack profile population (not time!)
- **Y-axis**: Shows stack depth
- **Width of boxes**: Proportional to the time spent in that function

## Prerequisites

- Java 11 or higher
- Maven 3.6+
- [async-profiler](https://github.com/async-profiler/async-profiler) (recommended for Java)

## Project Structure

```
flamegraph-test/
├── pom.xml
├── README.md
└── src/
    └── main/
        └── java/
            └── com/
                └── example/
                    └── flamegraph/
                        └── FlameGraphDemo.java
```

## Building the Project

```bash
mvn clean package
```

## Running the Demo

```bash
# Run with Maven
mvn exec:java

# Or run the JAR directly
java -jar target/flamegraph-demo-1.0-SNAPSHOT.jar

# With custom iteration count
java -jar target/flamegraph-demo-1.0-SNAPSHOT.jar 100
```

---

## Profiling with async-profiler

### Step 1: Download async-profiler

```bash
# Download the latest release for your platform
# From: https://github.com/async-profiler/async-profiler/releases

# Linux example:
wget https://github.com/async-profiler/async-profiler/releases/download/v3.0/async-profiler-3.0-linux-x64.tar.gz
tar -xzf async-profiler-3.0-linux-x64.tar.gz
cd async-profiler-3.0-linux-x64
```

### Step 2: Profile the Java Application

**Option A: Profile from start (recommended for short-lived apps)**

```bash
# Generate HTML flamegraph directly
./asprof -d 30 -f flamegraph.html -o flamegraph java -jar /path/to/flamegraph-demo-1.0-SNAPSHOT.jar 100
```

**Option B: Attach to running process**

```bash
# Find the Java process ID
jps -l

# Attach and profile for 30 seconds, output as HTML flamegraph
./asprof -d 30 -f flamegraph.html -o flamegraph <PID>
```

**Option C: Start/Stop profiling manually**

```bash
# Start profiling
./asprof start <PID>

# Let the application run...

# Stop and generate flamegraph
./asprof stop -f flamegraph.html -o flamegraph <PID>
```

### Step 3: View the FlameGraph

Open the generated `flamegraph.html` file in a web browser. The interactive SVG allows you to:
- Click on frames to zoom in
- Search for specific methods
- See percentage of time in each function

---

## Alternative: Using JFR + FlameGraph Scripts

### Using Java Flight Recorder (JFR)

```bash
# Run with JFR enabled
java -XX:+FlightRecorder \
     -XX:StartFlightRecording=duration=60s,filename=recording.jfr \
     -jar target/flamegraph-demo-1.0-SNAPSHOT.jar 100
```

### Convert JFR to FlameGraph

Clone the FlameGraph repository:

```bash
git clone https://github.com/brendangregg/FlameGraph.git
```

Use a JFR-to-collapsed-stacks converter:

```bash
# Using jfr-flame-graph converter
# https://github.com/chrishantha/jfr-flame-graph

java -jar jfr-flame-graph.jar -f recording.jfr -o collapsed.txt
./FlameGraph/flamegraph.pl collapsed.txt > flamegraph.svg
```

---

## Understanding the Demo Code

The `FlameGraphDemo.java` contains several CPU-intensive methods to demonstrate different patterns in flamegraphs:

| Method | Purpose | What to Look For |
|--------|---------|------------------|
| `computeFibonacci()` | Recursive calls | Deep, narrow towers (recursive depth) |
| `sortLargeArray()` | Collection sorting | Wide boxes for sort algorithms |
| `processStrings()` | String manipulation | StringBuilder and String method calls |
| `calculatePrimes()` | CPU computation | Flat, wide boxes for math operations |

---

## Common async-profiler Options

| Option | Description |
|--------|-------------|
| `-d <seconds>` | Duration of profiling |
| `-f <file>` | Output file name |
| `-o flamegraph` | Output format (flamegraph HTML) |
| `-e cpu` | Profile CPU usage (default) |
| `-e alloc` | Profile memory allocations |
| `-e wall` | Wall-clock profiling |
| `-e lock` | Profile lock contention |
| `-i <interval>` | Sampling interval in nanoseconds |

### Example: Memory Allocation Profiling

```bash
./asprof -d 30 -e alloc -f alloc-flamegraph.html -o flamegraph java -jar target/flamegraph-demo-1.0-SNAPSHOT.jar
```

---

## Troubleshooting

### Permission denied on Linux

```bash
# Allow perf events for non-root users
echo 1 | sudo tee /proc/sys/kernel/perf_event_paranoid

# Or run with sudo
sudo ./asprof -d 30 -f flamegraph.html -o flamegraph <PID>
```

### Symbols not showing

Add JVM flags to preserve frame pointers:

```bash
java -XX:+PreserveFramePointer -jar target/flamegraph-demo-1.0-SNAPSHOT.jar
```

---

## Official Documentation & Resources

### FlameGraph
- **Original Repository**: https://github.com/brendangregg/FlameGraph
- **Brendan Gregg's FlameGraph Page**: https://www.brendangregg.com/flamegraphs.html
- **FlameGraph Documentation**: https://github.com/brendangregg/FlameGraph#flamegraph

### async-profiler
- **Repository**: https://github.com/async-profiler/async-profiler
- **Documentation**: https://github.com/async-profiler/async-profiler#readme
- **Profiling Modes**: https://github.com/async-profiler/async-profiler#profiling-modes

### Java Flight Recorder
- **Oracle JFR Guide**: https://docs.oracle.com/en/java/javase/17/jfapi/
- **JFR Event Streaming**: https://openjdk.org/jeps/349

### Additional Tools
- **JFR FlameGraph Converter**: https://github.com/chrishantha/jfr-flame-graph
- **IntelliJ Profiler**: https://www.jetbrains.com/help/idea/profiler-intro.html

---

## License

This demo project is provided for educational purposes.
