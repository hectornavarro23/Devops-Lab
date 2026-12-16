pipeline {
    agent any

    parameters {
        string(name: 'ROLLBACK_TO', defaultValue: '', description: 'Build number to redeploy. Leave empty for a normal build.')
    }

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        IMAGE = 'inventory-api'
        TAG   = "${params.ROLLBACK_TO ?: env.BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'git log -1 --oneline'
            }
        }

        stage('Test') {
            when { expression { !params.ROLLBACK_TO } }
            agent { docker { image 'python:3.12-slim'; reuseNode true } }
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
            post { always { junit 'app/test-results.xml' } }
        }

        stage('Build image') {
            when { expression { !params.ROLLBACK_TO } }
            steps {
                sh 'docker build --build-arg APP_VERSION=$TAG -t $IMAGE:$TAG -t $IMAGE:latest app/'
            }
        }

        stage('Deploy') {
            when { expression { env.BRANCH_NAME == null || env.BRANCH_NAME == 'main' } }
            steps {
                sh '''
                    docker image inspect $IMAGE:$TAG > /dev/null
                    docker rm -f $IMAGE || true
                    docker run -d --name $IMAGE --restart unless-stopped -p 8000:8000 $IMAGE:$TAG
                '''
            }
        }

        stage('Smoke test') {
            when { expression { env.BRANCH_NAME == null || env.BRANCH_NAME == 'main' } }
            steps {
                sh '''
                    for i in $(seq 1 15); do
                      if curl -fs http://docker:8000/health | grep -q '"status": *"ok"'; then
                        echo "Smoke test passed"; curl -s http://docker:8000/health; exit 0
                      fi
                      sleep 2
                    done
                    echo "Smoke test FAILED"; docker logs $IMAGE || true; exit 1
                '''
            }
        }
    }

    post {
        success { echo "Deployed ${env.IMAGE}:${env.TAG} -> http://localhost:8000/health" }
        failure { echo 'Pipeline failed. Check the stage logs.' }
        always  { cleanWs() }
    }
}