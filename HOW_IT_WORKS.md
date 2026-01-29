# How FlameGraph Profiling Works

This document explains the technical details of how flamegraph profiling works and the steps used to profile the Java demo application.

## Table of Contents

1. [Profiling Fundamentals](#profiling-fundamentals)
2. [How async-profiler Works](#how-async-profiler-works)
3. [FlameGraph Visualization](#flamegraph-visualization)
4. [Step-by-Step: What We Did](#step-by-step-what-we-did)
5. [Troubleshooting Permission Issues](#troubleshooting-permission-issues)

---

## Profiling Fundamentals

### What is Sampling Profiling?

Profiling is the process of measuring where a program spends its time. There are two main approaches:

| Type | How it Works | Overhead |
|------|--------------|----------|
| **Instrumentation** | Inserts measurement code into every function | High (10-100x slowdown) |
| **Sampling** | Periodically captures stack traces | Low (1-5% overhead) |

**async-profiler uses sampling**, which works like this:

```
Time →  ─────────────────────────────────────────────────────────
        │     │     │     │     │     │     │     │     │     │
        ▼     ▼     ▼     ▼     ▼     ▼     ▼     ▼     ▼     ▼
     Sample Sample Sample Sample Sample Sample Sample Sample Sample Sample
```

At regular intervals (default: every 10ms), the profiler:
1. Pauses the program momentarily
2. Captures the current call stack of each thread
3. Records which functions are on the stack
4. Resumes the program

### Statistical Accuracy

If a function appears in 30% of the samples, it's consuming approximately 30% of CPU time. More samples = more accuracy.

```
Example: 1000 samples over 10 seconds

Function A: appeared in 450 samples → ~45% CPU time
Function B: appeared in 300 samples → ~30% CPU time
Function C: appeared in 250 samples → ~25% CPU time
```

---

## How async-profiler Works

### Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Java Application                         │
│  ┌─────────────────────────────────────────────────────┐    │
│  │                      JVM                             │    │
│  │   ┌───────────┐    ┌───────────┐    ┌───────────┐   │    │
│  │   │  Thread 1 │    │  Thread 2 │    │  Thread N │   │    │
│  │   └─────┬─────┘    └─────┬─────┘    └─────┬─────┘   │    │
│  │         │                │                │         │    │
│  └─────────┼────────────────┼────────────────┼─────────┘    │
│            │                │                │              │
│            ▼                ▼                ▼              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │           async-profiler (native agent)              │    │
│  │                                                      │    │
│  │   • Attaches via JVMTI (JVM Tool Interface)         │    │
│  │   • Uses AsyncGetCallTrace for safe stack walking   │    │
│  │   • Captures native + Java frames                   │    │
│  └──────────────────────┬───────────────────────────────┘    │
└─────────────────────────┼───────────────────────────────────┘
                          │
                          ▼
              ┌───────────────────────┐
              │   Signal Source       │
              │  (perf_events/itimer) │
              └───────────────────────┘
```

### Signal Sources (Profiling Modes)

async-profiler can use different mechanisms to trigger sampling:

#### 1. perf_events (Linux kernel) - Default
```bash
asprof -e cpu -d 30 -f output.html <PID>
```
- Uses Linux kernel's performance monitoring
- Most accurate, includes kernel time
- Requires `perf_event_paranoid ≤ 1` or root access

#### 2. itimer (POSIX timer) - Fallback
```bash
asprof -e itimer -d 30 -f output.html <PID>
```
- Uses `setitimer()` system call
- Works without special permissions
- Only captures user-space CPU time
- **This is what we used** due to permission restrictions

#### 3. wall-clock
```bash
asprof -e wall -d 30 -f output.html <PID>
```
- Samples all threads regardless of state
- Useful for I/O-bound applications
- Shows where threads are waiting

### Data Collection Process

```
1. ATTACH TO JVM
   asprof attaches to the running JVM via JVMTI

2. REGISTER SIGNAL HANDLER
   Sets up handler for SIGPROF (itimer) or perf_event

3. SAMPLING LOOP
   ┌─────────────────────────────────────────┐
   │  Signal fires (every ~10ms)             │
   │              │                          │
   │              ▼                          │
   │  AsyncGetCallTrace() captures stack     │
   │              │                          │
   │              ▼                          │
   │  Store: [methodA → methodB → methodC]   │
   │              │                          │
   │              ▼                          │
   │  Increment counter for this stack       │
   └──────────────────────────────┬──────────┘
                                  │
                                  ▼ (repeat for duration)

4. GENERATE OUTPUT
   Aggregate all stacks → Create flamegraph HTML/SVG
```

---

## FlameGraph Visualization

### Anatomy of a FlameGraph

```
         ┌─────────────────────────────────────────────────────────┐
         │                        main()                            │  ← Bottom: entry point
         ├─────────────────────────────┬───────────────────────────┤
         │        runWorkload()        │       runWorkload()        │  ← Called functions
         ├──────────────┬──────────────┼─────────────┬─────────────┤
         │ fibonacci()  │ sortArray()  │ fibonacci() │ primes()    │  ← Deeper calls
         ├──────┬───────┼──────────────┼──────┬──────┼─────────────┤
         │ fib()│ fib() │              │ fib()│fib() │ isPrime()   │  ← Leaf functions
         └──────┴───────┴──────────────┴──────┴──────┴─────────────┘

         ◄──────────────────── WIDTH = TIME ────────────────────────►
```

### Reading a FlameGraph

| Aspect | Meaning |
|--------|---------|
| **Y-axis (height)** | Stack depth - taller = deeper call stack |
| **X-axis (width)** | Time spent - wider = more CPU time |
| **Color** | Random (for visual distinction), not meaningful |
| **Order** | Alphabetical by function name (not chronological!) |

### Identifying Performance Issues

```
PATTERN 1: Wide boxes at the top (leaf functions)
┌─────────────────────────────────────────┐
│              someMethod()               │  ← This method is slow
└─────────────────────────────────────────┘
→ The function itself is doing heavy work

PATTERN 2: Narrow but tall towers
    ┌──┐
    │  │
    │  │
    │  │  ← Deep recursion
    │  │
    │  │
────┴──┴────
→ Deep recursion or call chain (like our fibonacci)

PATTERN 3: Wide box with many small children
┌─────────────────────────────────────────┐
│              parentMethod()             │
├───┬───┬───┬───┬───┬───┬───┬───┬───┬───┤
│ a │ b │ c │ d │ e │ f │ g │ h │ i │ j │  ← Many small calls
└───┴───┴───┴───┴───┴───┴───┴───┴───┴───┘
→ Method calls many small functions (orchestration overhead)
```

---

## Step-by-Step: What We Did

### 1. Started the Java Application in Background

```bash
java -jar target/flamegraph-demo-1.0-SNAPSHOT.jar &
```

This runs the demo app which continuously executes CPU-intensive workloads:
- `computeFibonacci()` - Recursive calculations
- `sortLargeArray()` - Sorting 100,000 integers
- `processStrings()` - String manipulation
- `calculatePrimes()` - Prime number computation

### 2. Found the Process ID (PID)

```bash
pgrep -f "flamegraph-demo"
# Output: 16252
```

The profiler needs the PID to attach to the correct JVM process.

### 3. Attempted Default Profiling (Failed)

```bash
asprof -d 15 -f flamegraph.html -o flamegraph 16252
```

**Error:** `perf_event_open failed: Permission denied`

This failed because the system has `kernel.perf_event_paranoid=4` (most restrictive).

### 4. Used itimer Mode (Success)

```bash
asprof -d 15 -e itimer -f flamegraph.html -o flamegraph 16252
```

**Parameters explained:**
| Flag | Meaning |
|------|---------|
| `-d 15` | Profile for 15 seconds |
| `-e itimer` | Use POSIX itimer instead of perf_events |
| `-f flamegraph.html` | Output filename |
| `-o flamegraph` | Output format (interactive HTML) |
| `16252` | Target process PID |

### 5. What Happened During Profiling

```
Timeline (15 seconds):
────────────────────────────────────────────────────────────────►

0s                              7.5s                           15s
│                                │                               │
▼                                ▼                               ▼
┌──────────────────────────────────────────────────────────────┐
│  ~1500 samples captured (100 samples/second × 15 seconds)    │
│                                                              │
│  Each sample records the complete call stack:                │
│                                                              │
│  Sample #1:    main → runWorkload → fibonacci → fibonacci    │
│  Sample #2:    main → runWorkload → sortLargeArray           │
│  Sample #3:    main → runWorkload → fibonacci → fibonacci    │
│  Sample #4:    main → runWorkload → calculatePrimes → isPrime│
│  ...                                                         │
└──────────────────────────────────────────────────────────────┘
                              │
                              ▼
              ┌───────────────────────────────┐
              │  Aggregate identical stacks   │
              │  Count occurrences            │
              │  Generate HTML visualization  │
              └───────────────────────────────┘
                              │
                              ▼
                      flamegraph.html
```

### 6. Generated Output

The resulting `flamegraph.html` is an interactive SVG that shows:
- Which methods consumed the most CPU time
- The call hierarchy leading to those methods
- Relative proportions of time in each code path

---

## Troubleshooting Permission Issues

### The perf_event_paranoid Setting

Linux restricts access to performance monitoring via `/proc/sys/kernel/perf_event_paranoid`:

| Value | Access Level |
|-------|--------------|
| -1 | No restrictions (full access) |
| 0 | Allow access to CPU-specific data |
| 1 | Allow user-space profiling (recommended) |
| 2 | Allow user-space profiling, no kernel |
| 3+ | Deny all perf_event access |

### Check Current Setting

```bash
cat /proc/sys/kernel/perf_event_paranoid
```

### Solutions

**Option 1: Temporarily allow profiling (until reboot)**
```bash
echo 1 | sudo tee /proc/sys/kernel/perf_event_paranoid
```

**Option 2: Permanently allow profiling**
```bash
echo 'kernel.perf_event_paranoid=1' | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

**Option 3: Use itimer mode (no special permissions needed)**
```bash
asprof -e itimer -d 30 -f output.html <PID>
```

**Option 4: Run profiler as root**
```bash
sudo asprof -d 30 -f output.html <PID>
```

---

## References

- [async-profiler GitHub](https://github.com/async-profiler/async-profiler)
- [FlameGraph by Brendan Gregg](https://github.com/brendangregg/FlameGraph)
- [Brendan Gregg's FlameGraph Page](https://www.brendangregg.com/flamegraphs.html)
- [JVMTI Documentation](https://docs.oracle.com/en/java/javase/17/docs/specs/jvmti.html)
- [Linux perf_event_paranoid](https://www.kernel.org/doc/html/latest/admin-guide/perf-security.html)
