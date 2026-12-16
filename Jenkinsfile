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

        stage('Deploy') {
    // Single-branch jobs have no BRANCH_NAME; multibranch jobs do.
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
        success { echo "Build ${env.BUILD_NUMBER} OK - image ${env.IMAGE}:${env.TAG}" }
        failure { echo 'Build failed - open the stage logs to see why.' }
        always  { cleanWs() }
    }
}
