package com.example.flamegraph;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * Demo application for generating CPU-intensive workloads
 * suitable for profiling with async-profiler and FlameGraph visualization.
 */
public class FlameGraphDemo {

    private static final Random random = new Random();

    private static volatile boolean running = true;

    public static void main(String[] args) {
        System.out.println("FlameGraph Demo - Starting CPU-intensive workload...");
        System.out.println("Profile this application using async-profiler to generate flamegraphs.");
        System.out.println("Press Ctrl+C to stop.");
        System.out.println("PID: " + ProcessHandle.current().pid());
        System.out.println();

        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            running = false;
            System.out.println("\nShutting down...");
        }));

        int iteration = 0;
        while (running) {
            iteration++;
            System.out.printf("Iteration %d%n", iteration);
            runWorkload();
        }

        System.out.println("Workload stopped!");
    }

    private static void runWorkload() {
        // Mix of different CPU-intensive operations
        computeFibonacci();
        sortLargeArray();
        processStrings();
        calculatePrimes();
    }

    /**
     * Recursive Fibonacci calculation - creates deep call stacks
     */
    private static void computeFibonacci() {
        for (int i = 0; i < 5; i++) {
            fibonacci2(30 + random.nextInt(5));
        }
    }

    private static long fibonacci2(int n) {
        if (n <= 1) return n;
        return fibonacci2(n - 1) + fibonacci2(n - 2);
    }

    /**
     * Array sorting - memory and CPU intensive
     */
    private static void sortLargeArray() {
        List<Integer> numbers = new ArrayList<>();
        for (int i = 0; i < 100000; i++) {
            numbers.add(random.nextInt(1000000));
        }
        numbers.sort(Integer::compareTo);
    }

    /**
     * String processing - common real-world workload
     */
    private static void processStrings() {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < 10000; i++) {
            sb.append("FlameGraph-Demo-String-").append(i).append("-");
            if (i % 100 == 0) {
                String processed = sb.toString().toUpperCase().toLowerCase();
                sb = new StringBuilder(processed.substring(0, Math.min(1000, processed.length())));
            }
        }
    }

    /**
     * Prime number calculation - pure CPU work
     */
    private static void calculatePrimes() {
        int count = 0;
        int num = 2;
        while (count < 5000) {
            if (isPrime(num)) {
                count++;
            }
            num++;
        }
    }

    private static boolean isPrime(int n) {
        if (n < 2) return false;
        if (n == 2) return true;
        if (n % 2 == 0) return false;
        for (int i = 3; i * i <= n; i += 2) {
            if (n % i == 0) return false;
        }
        return true;
    }
}
