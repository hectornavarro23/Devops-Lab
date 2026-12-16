// Starter pipeline for the DevOps Practice Lab.
// Exercise 05 asks you to extend it step by step; the finished version is in
// exercises/solutions/Jenkinsfile.final
pipeline {
    agent any

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        IMAGE = "inventory-api"
        TAG   = "${env.BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Test') {
            agent {
                docker {
                    image 'python:3.12-slim'
                    reuseNode true
                }
            }
            steps {
                dir('app') {
                    sh '''
                        python -m venv .venv
                        . .venv/bin/activate
                        pip install -q -r requirements-dev.txt
                        flake8 app.py --max-line-length 100
                        pytest --junitxml=test-results.xml
                    '''
                }
            }
            post {
                always { junit 'app/test-results.xml' }
            }
        }

        stage('Build image') {
            steps {
                sh 'docker build --build-arg APP_VERSION=$TAG -t $IMAGE:$TAG -t $IMAGE:latest app/'
            }
        }

        // TODO (exercise 05): add "Deploy" and "Smoke test" stages here.
    }

    post {
        success { echo "Build ${env.BUILD_NUMBER} OK - image ${env.IMAGE}:${env.TAG}" }
        failure { echo 'Build failed - open the stage logs to see why.' }
        always  { cleanWs() }
    }
}
