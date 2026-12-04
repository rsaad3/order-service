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
                        echo "Checking Java version..."

                        java -version

                        echo "Checking Maven version..."

                        chmod +x mvnw

                        ./mvnw -version

                        echo "Running Maven Build..."

                        ./mvnw -B clean verify
                    '''
                }
            }
        }

        stage('SonarQube Analysis') {
                    steps {

                        withSonarQubeEnv('SonarQube-Local') {

                            withEnv([
                                'JAVA_HOME=/opt/java/openjdk-17',
                                'PATH+JAVA17=/opt/java/openjdk-17/bin'
                            ]) {

                                sh '''
                                    ./mvnw -B sonar:sonar \
                                      -Dsonar.projectKey=order-service \
                                      -Dsonar.projectName="Order Service"
                                '''
                            }
                        }
                    }
                }

        stage('Quality Gate') {
                    steps {

                        timeout(time: 5, unit: 'MINUTES') {

                            waitForQualityGate(
                                abortPipeline: true
                            )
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