pipeline {
  agent {
    label 'build-jenkins-base'
  }

  options {
    disableConcurrentBuilds()
    timestamps()
    timeout(time: 20, unit: 'MINUTES')
    buildDiscarder(logRotator(numToKeepStr: '20', artifactNumToKeepStr: '10'))
  }

  environment {
    CI = 'true'
    CI_REPORTS_DIR = 'reports'
  }

  stages {
    stage('Prepare') {
      steps {
        sh 'rm -rf reports && mkdir -p reports && chmod +x .ci/*.sh'
      }
    }

    stage('Bash Syntax') {
      steps {
        sh '.ci/lint-bash-syntax.sh'
      }
    }

    stage('Bootstrap CI Tools') {
      steps {
        sh '.ci/bootstrap-ci-tools.sh'
      }
    }

    stage('ShellCheck') {
      steps {
        sh '.ci/lint-shellcheck.sh'
      }
    }

    stage('Policy Validation') {
      steps {
        sh '.ci/verify-workshop-policy.sh'
      }
    }

    stage('Lifecycle Smoke Tests') {
      steps {
        sh '.ci/smoke-local-lifecycle.sh'
      }
    }

    stage('Optional External Checks') {
      when {
        expression { env.RUN_EXTERNAL_SKILL_CHECKS == 'true' }
      }
      steps {
        timeout(time: 5, unit: 'MINUTES') {
          sh '.ci/smoke-external-references.sh'
        }
      }
    }
  }

  post {
    always {
      archiveArtifacts artifacts: 'reports/**/*', allowEmptyArchive: true
      junit testResults: 'reports/junit-*.xml', allowEmptyResults: true
      echo 'Pipeline completed.'
    }
  }
}
