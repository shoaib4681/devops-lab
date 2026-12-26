pipeline {
    agent any

    environment {
        IMAGE_NAME = 'inventory-api'
        CONTAINER_NAME = 'inventory-api'
    }

    triggers {
        // check github for new commits every minute
        pollSCM('* * * * *')
    }

    stages {
        stage('Install Dependencies') {
            steps {
                sh 'node -v && npm -v'
                sh 'npm ci'
            }
        }

        stage('Test') {
            steps {
                sh 'npm test'
            }
        }

        stage('Build Docker Image') {
            steps {
                sh 'docker build -t $IMAGE_NAME:$BUILD_NUMBER -t $IMAGE_NAME:latest .'
            }
        }

        stage('Deploy') {
            steps {
                sh '''
                    docker rm -f $CONTAINER_NAME || true
                    docker run -d --name $CONTAINER_NAME --restart unless-stopped -p 3000:3000 $IMAGE_NAME:latest
                    sleep 5
                    curl -sf http://localhost:3000/health
                '''
            }
        }
    }

    post {
        success {
            echo "Build ${BUILD_NUMBER} deployed on port 3000"
        }
        failure {
            echo 'Pipeline failed so the deploy stage was skipped'
        }
    }
}
