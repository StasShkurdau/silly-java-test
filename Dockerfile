FROM eclipse-temurin:11-jdk

RUN apt-get update && apt-get install -y --no-install-recommends \
    procps \
    findutils \
    && rm -rf /var/lib/apt/lists/*

COPY async-profiler-3.0-linux-x64 /opt/async-profiler
RUN chmod +x /opt/async-profiler/bin/asprof

COPY profile.sh /opt/async-profiler/profile.sh
RUN chmod +x /opt/async-profiler/profile.sh

WORKDIR /app

COPY target/flamegraph-demo-1.0-SNAPSHOT.jar /app/app.jar
COPY entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh

ENV PROFILE_DURATION=30
ENV PROFILE_EVENT=cpu
ENV PROFILE_INTERVAL=300
ENV PROFILE_MAX_FILES=10

ENTRYPOINT ["/app/entrypoint.sh"]
