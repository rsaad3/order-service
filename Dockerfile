
# ==========================================
# Stage 1: Build Spring Boot Application
# ==========================================
FROM maven:3.9.9-eclipse-temurin-17 AS build

WORKDIR /app

# Copy Maven project configuration
COPY pom.xml ./

# Download dependencies
RUN mvn -B dependency:go-offline

# Copy application source code
COPY src ./src

# Build executable JAR
RUN mvn -B clean package -DskipTests


# ==========================================
# Stage 2: Runtime Image
# ==========================================
FROM eclipse-temurin:17-jre

WORKDIR /app

# Create non-root user
RUN useradd --system --uid 10001 spring

# Copy executable JAR
COPY --from=build /app/target/order-service-0.0.1-SNAPSHOT.jar app.jar

# Run as non-root user
USER 10001

EXPOSE 8081

ENTRYPOINT ["java", "-jar", "app.jar"]
