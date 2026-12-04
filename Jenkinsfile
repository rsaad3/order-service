
pipeline {

    agent {
        label 'java17'
    }

    environment {
        DOCKER_IMAGE = 'rsaad3/enterprise-order-service'
        IMAGE_VERSION = '1.0.0'
    }

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        skipDefaultCheckout(true)
    }

    stages {

        // =====================================
        // 1. Checkout
        // =====================================

        stage('Checkout') {
            steps {
                echo 'Checking out source code...'

                checkout scm

                sh 'git --version'
            }
        }


        // =====================================
        // 2. Maven Build & Test
        // =====================================

        stage('Build and Test') {
            steps {
                echo 'Building application using Java 17'

                withEnv([
                    'JAVA_HOME=/opt/java/openjdk-17',
                    'PATH+JAVA17=/opt/java/openjdk-17/bin'
                ]) {

                    sh '''
                        java -version

                        chmod +x mvnw

                        ./mvnw -version

                        ./mvnw -B clean verify
                    '''
                }
            }
        }


        // =====================================
        // 3. SonarQube Analysis
        // =====================================

        stage('SonarQube Analysis') {
            steps {

                echo 'Starting SonarQube Analysis...'

                withSonarQubeEnv('SonarQube-Local') {

                    withEnv([
                        'JAVA_HOME=/opt/java/openjdk',
                        'PATH+JAVA21=/opt/java/openjdk/bin',
                        'SONAR_PROJECT_JDK=/opt/java/openjdk-17'
                    ]) {

                        sh '''
                            echo "Checking Java runtime for Sonar Scanner..."

                            java -version

                            echo "Running SonarQube Maven Scanner..."

                            ./mvnw -B \
                              org.sonarsource.scanner.maven:sonar-maven-plugin:5.4.0.6343:sonar \
                              -Dsonar.projectKey=order-service \
                              -Dsonar.projectName="Order Service" \
                              -Dsonar.java.jdkHome=$SONAR_PROJECT_JDK
                        '''
                    }
                }
            }
        }


        // =====================================
        // 4. Quality Gate
        // =====================================

        stage('Quality Gate') {
            steps {

                timeout(time: 5, unit: 'MINUTES') {

                    script {

                        def qualityGate = waitForQualityGate()

                        def status = qualityGate.status

                        def sonarDashboard =
                            'http://localhost:9000/dashboard?id=order-service'

                        if (status == 'OK') {

                            currentBuild.description =
                                "SonarQube Quality Gate: PASSED (OK) | Dashboard: ${sonarDashboard}"

                            echo 'SonarQube Quality Gate PASSED'

                        } else {

                            currentBuild.description =
                                "SonarQube Quality Gate: FAILED (${status}) | Dashboard: ${sonarDashboard}"

                            error(
                                "SonarQube Quality Gate failed: ${status}"
                            )
                        }
                    }
                }
            }
        }


        // =====================================
        // 5. Package Verification
        // =====================================

        stage('Package Verification') {
            steps {

                echo 'Verifying generated JAR...'

                sh '''
                    ls -lh target/*.jar
                '''
            }
        }


        // =====================================
        // 6. Docker Image Build
        // =====================================

        stage('Docker Image Build') {
            steps {

                echo 'Building Docker Image...'

                script {

                    env.GIT_SHORT_SHA = sh(
                        script: 'git rev-parse --short=12 HEAD',
                        returnStdout: true
                    ).trim()

                    echo "Git Commit: ${env.GIT_SHORT_SHA}"
                }

                sh '''
                    docker version

                    docker build --pull \
                      -t "$DOCKER_IMAGE:$IMAGE_VERSION" \
                      -t "$DOCKER_IMAGE:$GIT_SHORT_SHA" \
                      .
                '''

                echo 'Docker Image Build completed!'
            }
        }


        // =====================================
        // 7. Docker Hub Push
        // =====================================

        stage('Docker Hub Push') {
            steps {

                echo 'Pushing Docker Images to Docker Hub...'

                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_TOKEN'
                    )
                ]) {

                    sh '''
                        set +x

                        echo "$DOCKER_TOKEN" | docker login \
                          --username "$DOCKER_USER" \
                          --password-stdin

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        docker push "$DOCKER_IMAGE:$IMAGE_VERSION"

                        docker push "$DOCKER_IMAGE:$GIT_SHORT_SHA"
                    '''
                }

                echo 'Docker Hub Push completed successfully!'
            }
        }


        // =====================================
        // 8. Docker Deployment
        // =====================================

        stage('Docker Deployment') {
            steps {

                echo 'Starting Docker Deployment...'

                sh '''
                    set -e

                    IMAGE="$DOCKER_IMAGE:$GIT_SHORT_SHA"

                    CONTAINER_NAME="enterprise-order-service"

                    echo "=================================="
                    echo "Starting Deployment"
                    echo "Image: $IMAGE"
                    echo "Container: $CONTAINER_NAME"
                    echo "=================================="

                    # 1. Pull image from Docker Hub

                    docker pull "$IMAGE"

                    # 2. Remove existing container if exists

                    docker rm -f "$CONTAINER_NAME" || true

                    # 3. Run new container

                    docker run -d \
                      --name "$CONTAINER_NAME" \
                      --restart unless-stopped \
                      -p 8081:8081 \
                      "$IMAGE"

                    # 4. Wait for container startup

                    sleep 5

                    # 5. Verify container status

                    docker ps \
                      --filter "name=$CONTAINER_NAME"

                    RUNNING=$(docker inspect \
                      -f '{{.State.Running}}' \
                      "$CONTAINER_NAME")

                    if [ "$RUNNING" != "true" ]; then

                        echo "Deployment failed!"

                        docker logs "$CONTAINER_NAME"

                        exit 1
                    fi

                    echo "=================================="
                    echo "Deployment completed successfully!"
                    echo "Application Port: 8080"
                    echo "=================================="
                '''

                echo 'Docker Deployment completed successfully!'
            }
        }
    }


    // =====================================
    // Post Build Actions
    // =====================================

    post {

        always {

            junit(
                testResults: 'target/surefire-reports/*.xml',
                allowEmptyResults: true
            )
        }

        success {

            archiveArtifacts(
                artifacts: 'target/*.jar',
                fingerprint: true
            )

            echo 'Build, Tests, Quality Gate, Docker Push and Deployment passed!'

            echo 'Pipeline completed successfully!'
        }

        failure {

            echo 'Pipeline failed. Check build, SonarQube, Docker and Deployment results.'
        }
    }
}
