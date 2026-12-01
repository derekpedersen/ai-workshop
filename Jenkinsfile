pipeline {
  agent  {
    label 'build-jenkins-base'
  }

  options {
    disableConcurrentBuilds()
  }

  environment {
    CI = 'true'
  }

  stages {
    stage('Bash Syntax') {
      steps {
        sh 'chmod +x .ci/*.sh && .ci/lint-bash-syntax.sh'
      }
    }

    stage('Bootstrap CI Tools') {
      steps {
        sh '.ci/bootstrap-ci-tools.sh || true'
      }
    }

    stage('ShellCheck') {
      steps {
        sh 'SHELLCHECK_REQUIRED=false .ci/lint-shellcheck.sh'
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
        sh '.ci/smoke-external-references.sh'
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
