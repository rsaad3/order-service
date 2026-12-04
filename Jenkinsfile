pipeline {

    agent {
        label 'java17'
    }

    options {
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
        skipDefaultCheckout(true)
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Checking out source code...'
                checkout scm
                sh 'git --version'
            }
        }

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


        
stage('Quality Gate') {
    steps {
        timeout(time: 5, unit: 'MINUTES') {
            script {
                def qualityGate = waitForQualityGate()

                def status = qualityGate.status

                // Display result in Jenkins Build page
                currentBuild.description =
                    "SonarQube Quality Gate: ${status}"

                if (status == 'OK') {
                    echo "SonarQube Quality Gate PASSED"

                } else {
                    currentBuild.description =
                        "SonarQube Quality Gate: FAILED (${status})"

                    error("SonarQube Quality Gate failed: ${status}")
                }
            }
        }
    }
}


        stage('Package Verification') {
            steps {
                echo 'Verifying generated JAR...'

                sh '''
                    ls -lh target/*.jar
                '''
            }
        }
    }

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

            echo 'Build and Quality Gate passed!'
            echo 'Pipeline completed successfully!'
        }

        failure {
            echo 'Pipeline failed. Check build and SonarQube results.'
        }
    }
}