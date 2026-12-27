---
kind: tutorial

title: 'CKA Simulator B (Kubernetes 1.37) - 17 Exam Questions With Auto-Grading'

description: |
  Practice the CKA exam on a real kubeadm cluster (1 control plane + 2 workers):
  17 questions modeled after the Killer.sh CKA Simulator B,
  each with an automatic checker and a step-by-step solution.

categories:
  - kubernetes

tagz:
  - cka
  - kubeadm
  - certification

createdAt: 2026-12-25
updatedAt: 2026-12-27

playground:
  name: k8s-omni

  startupFiles:
    - path: /root/.ssh/config
      mode: "600"
      owner: "0:0"
      machines: [cplane-01]
      content: |
        Host *
          StrictHostKeyChecking no
          UserKnownHostsFile /dev/null
          LogLevel ERROR

  machines:
    - name: dev-machine
    - name: cplane-01
      users:
        - name: root
          default: true
          welcome: "CKA Simulator B - run 'cka status' to see the lab progress."
        - name: laborant
    - name: node-01
      users:
        - name: root
          default: true
        - name: laborant
    - name: node-02
      users:
        - name: root
          default: true
        - name: laborant

  tabs:
    - machine: cplane-01
    - machine: node-01
    - machine: node-02

tasks:
  init_cplane_sshkey:
    init: true
    machine: cplane-01
    timeout_seconds: 60
    run: |
      # fresh root key for this playground; the public part is served once to the workers
      mkdir -p /root/.ssh && chmod 700 /root/.ssh
      [ -f /root/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C cka-lab -f /root/.ssh/id_ed25519
      mkdir -p /tmp/cka-pub && cp /root/.ssh/id_ed25519.pub /tmp/cka-pub/key.pub
      setsid nohup python3 -m http.server 8765 --directory /tmp/cka-pub >/dev/null 2>&1 < /dev/null &
      sleep 1

  init_node1_ssh:
    init: true
    machine: node-01
    needs:
      - init_cplane_sshkey
    timeout_seconds: 120
    run: |
      mkdir -p /root/.ssh && chmod 700 /root/.ssh
      curl -fsS --retry 30 --retry-delay 2 --retry-all-errors http://cplane-01:8765/key.pub >> /root/.ssh/authorized_keys
      chmod 600 /root/.ssh/authorized_keys

  init_node2_ssh:
    init: true
    machine: node-02
    needs:
      - init_cplane_sshkey
    timeout_seconds: 120
    run: |
      mkdir -p /root/.ssh && chmod 700 /root/.ssh
      curl -fsS --retry 30 --retry-delay 2 --retry-all-errors http://cplane-01:8765/key.pub >> /root/.ssh/authorized_keys
      chmod 600 /root/.ssh/authorized_keys

  init_cluster_ready:
    init: true
    machine: cplane-01
    needs:
      - init_node1_ssh
      - init_node2_ssh
    timeout_seconds: 900
    run: |
      pkill -f 'http.server 8765' || true; rm -rf /tmp/cka-pub
      mkdir -p /root/.kube
      until [ -f /etc/kubernetes/admin.conf ]; do sleep 2; done
      [ -f /root/.kube/config ] || cp /etc/kubernetes/admin.conf /root/.kube/config
      export KUBECONFIG=/root/.kube/config
      # wait for the control plane + both workers to be Ready
      until [ "$(kubectl get nodes --no-headers 2>/dev/null | awk '$2=="Ready"' | wc -l)" -ge 3 ]; do sleep 5; done
      kubectl -n kube-system wait --for=condition=Ready pod -l k8s-app=kube-dns --timeout=300s
      ssh -nT node-01 true && ssh -nT node-02 true

  init_cka_repo:
    init: true
    machine: cplane-01
    needs:
      - init_cluster_ready
    timeout_seconds: 300
    run: |
      rm -rf /root/CKA-SimB-1.37
      git clone --depth 1 https://github.com/anhphan96/CKA-SimB-1.37.git /root/CKA-SimB-1.37
      chmod +x /root/CKA-SimB-1.37/scripts/* /root/CKA-SimB-1.37/*/*.bash
      ln -sf /root/CKA-SimB-1.37/scripts/cka /usr/local/bin/cka
      cka help >/dev/null
      # prompt: show the question that is set up, and warn while a question is still being prepared
      grep -q __cka_prompt /root/.bashrc 2>/dev/null || cat >> /root/.bashrc <<'EOS'
      __cka_prompt() { local b; b=$(cat /root/.cka-sima/busy 2>/dev/null) && kill -0 "${b%% *}" 2>/dev/null && printf '\033[33m[cka] Question %s is still being set up - wait before you start (cka status)\033[0m\n' "${b##* }"; }
      PROMPT_COMMAND="__cka_prompt${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
      PS1='[Q$(cat /root/.cka-sima/current 2>/dev/null || echo -)] '"$PS1"
      EOS

  init_helm:
    init: true
    machine: cplane-01
    timeout_seconds: 180
    run: |
      if ! command -v helm >/dev/null; then
        case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=amd64;; esac
        curl -fsSL --retry 3 "https://get.helm.sh/helm-v3.17.3-linux-$A.tar.gz" | tar xz -C /tmp
        install -m 0755 "/tmp/linux-$A/helm" /usr/local/bin/helm
      fi
      helm version --short

  init_q01:
    init: true
    machine: cplane-01
    needs:
      - init_cka_repo
      - init_helm
    timeout_seconds: 900
    run: |
      HOME=/root KUBECONFIG=/root/.kube/config cka goto 1

  verify_q1:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-1
    hintcheck: |
      if [ -f /root/.cka-sima/check-1.log ]; then
        echo "Last check of Question 1:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-1.log | head -6
      fi

  next_q1:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 1 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 1 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "1" ] && [ "$IN" = "NEXT" ]; then
        cka check 1 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 1 -lt 17 ]; then cka goto $((1 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q2:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-2
    hintcheck: |
      if [ -f /root/.cka-sima/check-2.log ]; then
        echo "Last check of Question 2:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-2.log | head -6
      fi

  next_q2:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 2 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 2 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "2" ] && [ "$IN" = "NEXT" ]; then
        cka check 2 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 2 -lt 17 ]; then cka goto $((2 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q3:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-3
    hintcheck: |
      if [ -f /root/.cka-sima/check-3.log ]; then
        echo "Last check of Question 3:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-3.log | head -6
      fi

  next_q3:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 3 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 3 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "3" ] && [ "$IN" = "NEXT" ]; then
        cka check 3 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 3 -lt 17 ]; then cka goto $((3 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q4:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-4
    hintcheck: |
      if [ -f /root/.cka-sima/check-4.log ]; then
        echo "Last check of Question 4:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-4.log | head -6
      fi

  next_q4:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 4 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 4 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "4" ] && [ "$IN" = "NEXT" ]; then
        cka check 4 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 4 -lt 17 ]; then cka goto $((4 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q5:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-5
    hintcheck: |
      if [ -f /root/.cka-sima/check-5.log ]; then
        echo "Last check of Question 5:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-5.log | head -6
      fi

  next_q5:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 5 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 5 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "5" ] && [ "$IN" = "NEXT" ]; then
        cka check 5 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 5 -lt 17 ]; then cka goto $((5 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q6:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-6
    hintcheck: |
      if [ -f /root/.cka-sima/check-6.log ]; then
        echo "Last check of Question 6:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-6.log | head -6
      fi

  next_q6:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 6 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 6 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "6" ] && [ "$IN" = "NEXT" ]; then
        cka check 6 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 6 -lt 17 ]; then cka goto $((6 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q7:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-7
    hintcheck: |
      if [ -f /root/.cka-sima/check-7.log ]; then
        echo "Last check of Question 7:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-7.log | head -6
      fi

  next_q7:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 7 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 7 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "7" ] && [ "$IN" = "NEXT" ]; then
        cka check 7 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 7 -lt 17 ]; then cka goto $((7 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q8:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-8
    hintcheck: |
      if [ -f /root/.cka-sima/check-8.log ]; then
        echo "Last check of Question 8:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-8.log | head -6
      fi

  next_q8:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 8 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 8 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "8" ] && [ "$IN" = "NEXT" ]; then
        cka check 8 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 8 -lt 17 ]; then cka goto $((8 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q9:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-9
    hintcheck: |
      if [ -f /root/.cka-sima/check-9.log ]; then
        echo "Last check of Question 9:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-9.log | head -6
      fi

  next_q9:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 9 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 9 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "9" ] && [ "$IN" = "NEXT" ]; then
        cka check 9 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 9 -lt 17 ]; then cka goto $((9 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q10:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-10
    hintcheck: |
      if [ -f /root/.cka-sima/check-10.log ]; then
        echo "Last check of Question 10:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-10.log | head -6
      fi

  next_q10:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 10 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 10 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "10" ] && [ "$IN" = "NEXT" ]; then
        cka check 10 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 10 -lt 17 ]; then cka goto $((10 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q11:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-11
    hintcheck: |
      if [ -f /root/.cka-sima/check-11.log ]; then
        echo "Last check of Question 11:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-11.log | head -6
      fi

  next_q11:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 11 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 11 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "11" ] && [ "$IN" = "NEXT" ]; then
        cka check 11 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 11 -lt 17 ]; then cka goto $((11 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q12:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-12
    hintcheck: |
      if [ -f /root/.cka-sima/check-12.log ]; then
        echo "Last check of Question 12:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-12.log | head -6
      fi

  next_q12:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 12 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 12 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "12" ] && [ "$IN" = "NEXT" ]; then
        cka check 12 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 12 -lt 17 ]; then cka goto $((12 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q13:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-13
    hintcheck: |
      if [ -f /root/.cka-sima/check-13.log ]; then
        echo "Last check of Question 13:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-13.log | head -6
      fi

  next_q13:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 13 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 13 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "13" ] && [ "$IN" = "NEXT" ]; then
        cka check 13 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 13 -lt 17 ]; then cka goto $((13 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q14:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-14
    hintcheck: |
      if [ -f /root/.cka-sima/check-14.log ]; then
        echo "Last check of Question 14:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-14.log | head -6
      fi

  next_q14:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 14 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 14 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "14" ] && [ "$IN" = "NEXT" ]; then
        cka check 14 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 14 -lt 17 ]; then cka goto $((14 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q15:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-15
    hintcheck: |
      if [ -f /root/.cka-sima/check-15.log ]; then
        echo "Last check of Question 15:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-15.log | head -6
      fi

  next_q15:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 15 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 15 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "15" ] && [ "$IN" = "NEXT" ]; then
        cka check 15 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 15 -lt 17 ]; then cka goto $((15 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q16:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-16
    hintcheck: |
      if [ -f /root/.cka-sima/check-16.log ]; then
        echo "Last check of Question 16:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-16.log | head -6
      fi

  next_q16:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 16 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 16 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "16" ] && [ "$IN" = "NEXT" ]; then
        cka check 16 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 16 -lt 17 ]; then cka goto $((16 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q17:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-17
    hintcheck: |
      if [ -f /root/.cka-sima/check-17.log ]; then
        echo "Last check of Question 17:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-17.log | head -6
      fi

  next_q17:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 17 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 17 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "17" ] && [ "$IN" = "NEXT" ]; then
        cka check 17 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 17 -lt 17 ]; then cka goto $((17 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi
---
Bộ đề luyện thi **CKA** gồm **17 câu**, dựng lại theo *Killer.sh CKA Simulator B (Kubernetes 1.37)*.
Bạn làm bài trên một cluster **kubeadm** thật. Nguồn: [github.com/anhphan96/CKA-SimB-1.37](https://github.com/anhphan96/CKA-SimB-1.37).

- `cplane-01`: control plane, nơi làm bài (đăng nhập `root`)
- `node-01`: worker
- `node-02`: worker

Các hostname trong đề gốc của Simulator được đổi thành tên máy ở bảng trên. Các đường dẫn `/course/...` giữ nguyên.

## Cách làm bài

Mỗi lúc chỉ **một câu** được dựng trên cluster. Khi playground khởi động xong, Question 1 đã sẵn sàng.

1. Làm bài trong tab **cplane-01**. Từ đó có thể `ssh node-01` và `ssh node-02`.
2. Muốn biết mình làm đúng chưa thì chạy `cka check N`: lệnh in PASS/FAIL từng tiêu chí. Câu đạt được đánh dấu ✅ ngay.
3. Chuyển câu bằng ô nhập ở cuối mỗi câu:
   - `NEXT`: chấm câu hiện tại, **dọn sạch môi trường** của câu đó, rồi dựng câu tiếp theo.
   - `SKIP`: bỏ qua không chấm, dọn môi trường rồi dựng câu tiếp theo.

   Việc dọn và dựng câu mới mất từ vài giây đến vài phút. Ô nhập chuyển sang trạng thái hoàn thành khi câu mới đã sẵn sàng.

Lệnh hỗ trợ trên `cplane-01`:

```bash
cka status      # câu đang dựng + các câu đã PASS
cka check 5     # chấm câu 5
cka goto 5      # dọn câu hiện tại, dựng câu 5
cka question 5  # in lại đề câu 5
```

::remark-box
---
kind: warning
---
- Khi chuyển câu, mọi thứ bạn tạo cho câu cũ đều bị xóa. Hãy chấm (`NEXT` hoặc `cka check N`) trước khi chuyển.
- Một câu đã được đánh dấu ✅ thì giữ nguyên ✅, kể cả khi bạn quay lại làm câu đó lần nữa.
- **Question 6** làm hỏng kubelet trên `cplane-01`; trong lúc làm câu này node control plane ở trạng thái `NotReady`.
- **Question 9** tạm dừng kube-scheduler; Pod mới sẽ `Pending` cho tới khi bạn bật lại scheduler.
::

## Question 1: DNS / FQDN / Headless Service

The Deployment `controller` in Namespace `lima-control` communicates with various cluster-internal endpoints by using their DNS FQDN values.

Update the ConfigMap used by the Deployment with the correct FQDN values for:

1. `DNS_1`: Service `kubernetes` in Namespace `default`
2. `DNS_2`: Headless Service `department` in Namespace `lima-workload`
3. `DNS_3`: Pod `section100` in Namespace `lima-workload`. It should work even if the Pod IP changes
4. `DNS_4`: A Pod with IP 1.2.3.4 in Namespace `kube-system`

Ensure the Deployment works with the updated values.

Note: You can use `nslookup` or `dig` inside a Pod of the controller Deployment

Documentation: [dns-pod-service](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# the four FQDN values
kubectl -n lima-control get cm -o yaml | grep DNS_
# controller Pods Running and Ready
kubectl -n lima-control get pods
# lookups succeed
kubectl -n lima-control logs deploy/controller --tail=8
kubectl -n lima-control exec deploy/controller \
  -- nslookup section100.section.lima-workload.svc.cluster.local
```
::

::simple-task
---
:tasks: tasks
:name: verify_q1
---
#active
Chưa chấm. Chạy `cka check 1` hoặc nhập `NEXT` bên dưới.

#completed
Question 1 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q1
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 1 sẽ bị dọn sạch, sau đó Question 2 được dựng.

#completed
Đã dọn Question 1. Question 2 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 1
---

```bash
kubectl -n lima-control get pod
# FAILED to resolve ...
kubectl -n lima-control logs deploy/controller
kubectl -n lima-workload get svc,endpointslice,pod -o wide

# test from a Pod (busybox)
kubectl run tmp --image=busybox:1 --rm -it --restart=Never -- sh
  nslookup kubernetes.default.svc.cluster.local
  # headless -> Pod IPs
  nslookup department.lima-workload.svc.cluster.local
  # hostname.subdomain
  nslookup section100.section.lima-workload.svc.cluster.local
  nslookup 1-2-3-4.kube-system.pod.cluster.local
  exit

kubectl -n lima-control edit cm control-config
#  DNS_1: kubernetes.default.svc.cluster.local
#  DNS_2: department.lima-workload.svc.cluster.local
#  DNS_3: section100.section.lima-workload.svc.cluster.local
#  DNS_4: 1-2-3-4.kube-system.pod.cluster.local

kubectl -n lima-control rollout restart deploy controller
kubectl -n lima-control rollout status deploy controller
kubectl -n lima-control logs deploy/controller
```
::

## Question 2: Create a Static Pod and Service

Create a Static Pod named `my-static-pod` in Namespace `default` on the controlplane node.

It should be of image `nginx:1-alpine` and have resource requests for **10m** CPU and **20Mi** memory.

Create a NodePort Service named `static-pod-service` which exposes that static Pod on port **80**.

Note: For verification check if the new Service has one Endpoint.

It should also be possible to access the Pod via the internal IP address of the controlplane node, for example using `curl <CONTROLPLANE_IP>:NODE_PORT`

Documentation: [static-pod](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# Running on cplane-01 (static Pod name has the node suffix)
kubectl get pod my-static-pod-cplane-01 -o wide
# 10m / 20Mi
kubectl get pod my-static-pod-cplane-01 \
  -o jsonpath='{.spec.containers[0].resources}'; echo
# NodePort 80:3xxxx
kubectl get svc static-pod-service
# one endpoint
kubectl get endpointslice \
  -l kubernetes.io/service-name=static-pod-service
NP=$(kubectl get svc static-pod-service \
  -o jsonpath='{.spec.ports[0].nodePort}')
# 200
curl -s -o /dev/null \
  -w '%{http_code}\n' $(kubectl get node cplane-01 \
  -o jsonpath='{.status.addresses[0].address}'):$NP
```
::

::simple-task
---
:tasks: tasks
:name: verify_q2
---
#active
Chưa chấm. Chạy `cka check 2` hoặc nhập `NEXT` bên dưới.

#completed
Question 2 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q2
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 2 sẽ bị dọn sạch, sau đó Question 3 được dựng.

#completed
Đã dọn Question 2. Question 3 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 2
---

```bash
cd /etc/kubernetes/manifests/
kubectl run my-static-pod --image=nginx:1-alpine -o yaml \
  --dry-run=client > my-static-pod.yaml
vim my-static-pod.yaml
#   resources:
#     requests:
#       cpu: 10m
#       memory: 20Mi
# my-static-pod-controlplane
kubectl get pod -A | grep my-static

kubectl expose pod my-static-pod-controlplane \
  --name static-pod-service --type=NodePort --port 80
kubectl get svc,endpointslice -l run=my-static-pod
IP=$(kubectl get node controlplane \
  -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
NP=$(kubectl get svc static-pod-service \
  -o jsonpath='{.spec.ports[0].nodePort}')
curl "$IP:$NP"
```
::

## Question 3: Kubelet client/server cert info

Node `node-01` has been added to the cluster using kubeadm and TLS bootstrapping.

Find the Issuer and Extended Key Usage values on `node-01` for:

1. Kubelet Client Certificate, the one used for outgoing connections to the `kube-apiserver`
2. Kubelet Server Certificate, the one used for incoming connections from the `kube-apiserver`

Write the information into file `/course/3/certificate-info.txt` (on the controlplane).

Note: You can connect to the worker node using: `ssh node-01`

Documentation: [kubelet-tls-bootstrapping](https://kubernetes.io/docs/reference/access-authn-authz/kubelet-tls-bootstrapping/), [certificates](https://kubernetes.io/docs/setup/best-practices/certificates/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
cat /course/3/certificate-info.txt
ssh node-01 'openssl x509 -noout -issuer -ext extendedKeyUsage -in /var/lib/kubelet/pki/kubelet-client-current.pem'
ssh node-01 'openssl x509 -noout -issuer -ext extendedKeyUsage -in /var/lib/kubelet/pki/kubelet.crt'
```
::

::simple-task
---
:tasks: tasks
:name: verify_q3
---
#active
Chưa chấm. Chạy `cka check 3` hoặc nhập `NEXT` bên dưới.

#completed
Question 3 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q3
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 3 sẽ bị dọn sạch, sau đó Question 4 được dựng.

#completed
Đã dọn Question 3. Question 4 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 3
---

```bash
ssh node-01
find /var/lib/kubelet/pki
openssl x509 -noout -text \
  -in /var/lib/kubelet/pki/kubelet-client-current.pem \
  | grep Issuer
openssl x509 -noout -text \
  -in /var/lib/kubelet/pki/kubelet-client-current.pem \
  | grep "Extended Key Usage" -A1
openssl x509 -noout -text -in /var/lib/kubelet/pki/kubelet.crt \
  | grep Issuer
openssl x509 -noout -text -in /var/lib/kubelet/pki/kubelet.crt \
  | grep "Extended Key Usage" -A1
exit

# /course/3/certificate-info.txt (on the controlplane), e.g.:
cat > /course/3/certificate-info.txt <<'EOF'
Issuer: CN = kubernetes
X509v3 Extended Key Usage: TLS Web Client Authentication
Issuer: CN = node-01-ca@1730211854
X509v3 Extended Key Usage: TLS Web Server Authentication
EOF
```
::

## Question 4: Pod Ready if Service is reachable

Do the following in Namespace `default`:

1. Create a Pod named `ready-if-service-ready` of image `nginx:1-alpine`
2. Configure a LivenessProbe which simply executes `command true`
3. Configure a ReadinessProbe which checks if the url `http://service-am-i-ready:80` is reachable. You can use `wget -T2 -O- http://service-am-i-ready:80` for this
4. Start the Pod and confirm it isn't ready because of the ReadinessProbe.

Then:

5. Create a second Pod named `am-i-ready` of image `nginx:1-alpine` with label `id: cross-server-ready`
6. The already existing Service `service-am-i-ready` should now have that second Pod as endpoint
7. Now the first Pod should be in ready state, check that

Documentation: [configure-liveness-readiness-startup-probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# both Running, both READY 1/1
kubectl get pod ready-if-service-ready am-i-ready -L id
# am-i-ready is the endpoint
kubectl get endpointslice \
  -l kubernetes.io/service-name=service-am-i-ready
kubectl get pod ready-if-service-ready -o yaml | grep -A6 \
  -E 'livenessProbe|readinessProbe'
```
::

::simple-task
---
:tasks: tasks
:name: verify_q4
---
#active
Chưa chấm. Chạy `cka check 4` hoặc nhập `NEXT` bên dưới.

#completed
Question 4 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q4
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 4 sẽ bị dọn sạch, sau đó Question 5 được dựng.

#completed
Đã dọn Question 4. Question 5 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 4
---

```bash
kubectl run ready-if-service-ready --image=nginx:1-alpine \
  --dry-run=client -o yaml > 4_pod1.yaml
# add to the container:
#   livenessProbe:
#     exec:
#       command:
#       - 'true'
#   readinessProbe:
#     exec:
#       command:
#       - sh
#       - -c
#       - 'wget -T2 -O- http://service-am-i-ready:80'
vim 4_pod1.yaml
kubectl create -f 4_pod1.yaml
kubectl get pod ready-if-service-ready          # 0/1
kubectl describe pod ready-if-service-ready | grep -i readiness

kubectl run am-i-ready --image=nginx:1-alpine \
  --labels="id=cross-server-ready"
# Endpoints: <am-i-ready IP>:80
kubectl describe svc service-am-i-ready
# 1/1 after a few seconds
kubectl get pod ready-if-service-ready
```
::

## Question 5: Kubectl sorting

Create two bash script files which use kubectl sorting to:

1. Write a command into `/course/5/find_pods.sh` which lists all Pods in all Namespaces sorted by their AGE (`metadata.creationTimestamp`)
2. Write a command into `/course/5/find_pods_uid.sh` which lists all Pods in all Namespaces sorted by field `metadata.uid`

Documentation: [quick-reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
cat /course/5/find_pods.sh /course/5/find_pods_uid.sh
bash /course/5/find_pods.sh | head -5           # oldest Pods first
bash /course/5/find_pods_uid.sh | head -5
```
::

::simple-task
---
:tasks: tasks
:name: verify_q5
---
#active
Chưa chấm. Chạy `cka check 5` hoặc nhập `NEXT` bên dưới.

#completed
Question 5 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q5
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 5 sẽ bị dọn sạch, sau đó Question 6 được dựng.

#completed
Đã dọn Question 5. Question 6 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 5
---

```bash
echo 'kubectl get pod -A --sort-by=.metadata.creationTimestamp' \
  > /course/5/find_pods.sh
echo 'kubectl get pod -A --sort-by=.metadata.uid' \
  > /course/5/find_pods_uid.sh
sh /course/5/find_pods.sh
sh /course/5/find_pods_uid.sh
```
::

## Question 6: Fix Kubelet

There seems to be an issue with the kubelet on the controlplane node.

It's not running.

1. Fix the kubelet and confirm that the node is available in Ready state.
2. Create a Pod called `success` in default Namespace of image `nginx:1-alpine`.

Note: the controlplane node is tainted here, so Pod success will be scheduled on a worker node.

In the simulator the controlplane has no taints.

Documentation: [debug-cluster](https://kubernetes.io/docs/tasks/debug/debug-cluster/), [kubelet-integration](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/kubelet-integration/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
systemctl is-active kubelet                       # active
kubectl get nodes                                 # cplane-01 Ready
kubectl get pod success -o wide                   # Running
```
::

::simple-task
---
:tasks: tasks
:name: verify_q6
---
#active
Chưa chấm. Chạy `cka check 6` hoặc nhập `NEXT` bên dưới.

#completed
Question 6 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q6
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 6 sẽ bị dọn sạch, sau đó Question 7 được dựng.

#completed
Đã dọn Question 6. Question 7 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 6
---

```bash
# controlplane NotReady (after ~40s)
kubectl get node
ps aux | grep kubelet                # not running
systemctl status kubelet             # status=203/EXEC
journalctl -u kubelet --no-pager | tail
# which file sets ExecStart
systemctl cat kubelet | grep -E "^# /|ExecStart"
cat /usr/lib/systemd/system/kubelet.service.d/10-kubeadm.conf \
  | grep ExecStart
/usr/local/bin/kubelet               # No such file or directory
whereis kubelet                      # /usr/bin/kubelet

vim /usr/lib/systemd/system/kubelet.service.d/10-kubeadm.conf
#   ExecStart=/usr/bin/kubelet $KUBELET_KUBECONFIG_ARGS ...
systemctl daemon-reload
systemctl restart kubelet
systemctl status kubelet             # active (running)
kubectl get node                     # Ready

kubectl run success --image nginx:1-alpine
kubectl get pod success -o wide
```
::

## Question 7: Etcd Operations

You have been tasked to perform the following etcd operations:

1. Run `etcd --version` and store the output at `/course/7/etcd-version`
2. Make a snapshot of etcd and save it at `/course/7/etcd-snapshot.db`

Note: the optional restore part of the simulator is not validated here.

Documentation: [configure-upgrade-etcd](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# etcd Version: 3.x
cat /course/7/etcd-version
ETCDCTL_API=3 etcdutl snapshot status /course/7/etcd-snapshot.db \
  -w table 2>/dev/null || \
  ETCDCTL_API=3 etcdctl snapshot status /course/7/etcd-snapshot.db \
    -w table
```
::

::simple-task
---
:tasks: tasks
:name: verify_q7
---
#active
Chưa chấm. Chạy `cka check 7` hoặc nhập `NEXT` bên dưới.

#completed
Question 7 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q7
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 7 sẽ bị dọn sạch, sau đó Question 8 được dựng.

#completed
Đã dọn Question 7. Question 8 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 7
---

```bash
# not installed on the host
etcd --version
# static Pod etcd-controlplane
kubectl -n kube-system get pod | grep etcd
kubectl -n kube-system exec etcd-controlplane -- etcd --version \
  > /course/7/etcd-version

grep -E \
  -- '--(cert|key|trusted-ca)-file|listen-client' /etc/kubernetes/manifests/etcd.yaml
etcdctl snapshot save /course/7/etcd-snapshot.db \
  --cacert /etc/kubernetes/pki/etcd/ca.crt \
  --cert /etc/kubernetes/pki/etcd/server.crt \
  --key /etc/kubernetes/pki/etcd/server.key
etcdutl snapshot status /course/7/etcd-snapshot.db -w table
```
::

## Question 8: Get Controlplane Information

Check how the controlplane components kubelet, `kube-apiserver`, `kube-scheduler`, `kube-controller-manager` and etcd are started/installed on the controlplane node.

Also find out the name of the DNS application and how it's started/installed in the cluster.

Write your findings into file `/course/8/controlplane-components.txt`.

The file should be structured like:

```bash
kubelet: [TYPE]
kube-apiserver: [TYPE]
kube-scheduler: [TYPE]
kube-controller-manager: [TYPE]
etcd: [TYPE]
dns: [TYPE] [NAME]
```

Choices of [TYPE] are: `not-installed`, `process`, `static-pod`, `pod`

Documentation: [components](https://kubernetes.io/docs/concepts/overview/components/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
cat /course/8/controlplane-components.txt
# kubelet runs as a process (systemd)
systemctl status kubelet | head -3
ls /etc/kubernetes/manifests                      # the static Pods
# coredns runs as a Deployment (pod)
kubectl -n kube-system get deploy
```
::

::simple-task
---
:tasks: tasks
:name: verify_q8
---
#active
Chưa chấm. Chạy `cka check 8` hoặc nhập `NEXT` bên dưới.

#completed
Question 8 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q8
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 8 sẽ bị dọn sạch, sau đó Question 9 được dựng.

#completed
Đã dọn Question 8. Question 9 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 8
---

```bash
ps aux | grep kubelet
# systemd service -> process
systemctl status kubelet
find /usr/lib/systemd | grep -E 'kube|etcd'
# apiserver, scheduler, controller-manager, etcd -> static-pod
ls /etc/kubernetes/manifests/
kubectl -n kube-system get pod -o wide
kubectl -n kube-system get deploy,ds     # coredns Deployment -> pod

cat > /course/8/controlplane-components.txt <<'EOF'
kubelet: process
kube-apiserver: static-pod
kube-scheduler: static-pod
kube-controller-manager: static-pod
etcd: static-pod
dns: pod coredns
EOF
```
::

## Question 9: Kill Scheduler, Manual Scheduling

1. Temporarily stop the `kube-scheduler` in a way that lets you start it again afterwards.
2. Create a single Pod named `manual-schedule` of image `httpd:2-alpine`, confirm it's created but not scheduled on any node.
3. Now you're the scheduler and have all its power, manually schedule that Pod on the controlplane node. Make sure it's running.
4. Start the `kube-scheduler` again and confirm it's running correctly by creating a second Pod named `manual-schedule2` of image `httpd:2-alpine` and check if it's running on a worker node.

Documentation: [kube-scheduler](https://kubernetes.io/docs/concepts/scheduling-eviction/kube-scheduler/), [nodename](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#nodename)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# kube-scheduler.yaml is back
ls /etc/kubernetes/manifests | grep scheduler
# Running
kubectl -n kube-system get pod -l component=kube-scheduler
# cplane-01 / a worker, both Running
kubectl get pod manual-schedule manual-schedule2 -o wide
```
::

::simple-task
---
:tasks: tasks
:name: verify_q9
---
#active
Chưa chấm. Chạy `cka check 9` hoặc nhập `NEXT` bên dưới.

#completed
Question 9 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q9
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 9 sẽ bị dọn sạch, sau đó Question 10 được dựng.

#completed
Đã dọn Question 9. Question 10 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 9
---

```bash
kubectl -n kube-system get pod | grep schedule
cd /etc/kubernetes/manifests/
mv kube-scheduler.yaml ..
# wait until kube-scheduler is gone
watch crictl ps

kubectl run manual-schedule --image=httpd:2-alpine
# Pending, NODE <none>
kubectl get pod manual-schedule -o wide

kubectl get pod manual-schedule -o yaml > 9.yaml
# spec.nodeName: controlplane
vim 9.yaml
kubectl replace --force -f 9.yaml
# Running on controlplane
kubectl get pod manual-schedule -o wide

mv ../kube-scheduler.yaml .
kubectl -n kube-system get pod | grep schedule    # Running
kubectl run manual-schedule2 --image=httpd:2-alpine
# manual-schedule2 on node-01
kubectl get pod -o wide | grep schedule
```
::

## Question 10: PV PVC Dynamic Provisioning

There is a backup Job which needs to be adjusted to use a PVC to store backups.

1. Create a StorageClass named `local-backup` which uses `provisioner: rancher.io/local-path` and `volumeBindingMode: WaitForFirstConsumer`. To prevent possible data loss the StorageClass should keep a PV retained even if a bound PVC is deleted.
2. Adjust the Job at `/course/10/backup.yaml` to use a PVC which requests **50Mi** storage and uses the new StorageClass.
3. The PV should be created automatically by the provisioner and not manually.
4. Deploy your changes, verify the Job completed once and the PVC was bound to a newly created PV.

Note: To `re-run` a Job, delete it and create it again

Documentation: [storage-classes](https://kubernetes.io/docs/concepts/storage/storage-classes/), [dynamic-provisioning](https://kubernetes.io/docs/concepts/storage/dynamic-provisioning/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# rancher.io/local-path Retain WaitForFirstConsumer
kubectl get sc local-backup \
  -o jsonpath='{.provisioner} {.reclaimPolicy} {.volumeBindingMode}'; echo
# Job COMPLETIONS 1/1, PVC Bound
kubectl -n project-bern get job,pvc
# a new PV created by the provisioner, RECLAIM Retain
kubectl get pv
```
::

::simple-task
---
:tasks: tasks
:name: verify_q10
---
#active
Chưa chấm. Chạy `cka check 10` hoặc nhập `NEXT` bên dưới.

#completed
Question 10 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q10
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 10 sẽ bị dọn sạch, sau đó Question 11 được dựng.

#completed
Đã dọn Question 10. Question 11 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 10
---

```bash
kubectl get sc
cat > sc.yaml <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-backup
provisioner: rancher.io/local-path
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
EOF
kubectl apply -f sc.yaml

cd /course/10 && cp backup.yaml backup.yaml_ori
vim backup.yaml
# add on top:
#   apiVersion: v1
#   kind: PersistentVolumeClaim
#   metadata:
#     name: backup-pvc
#     namespace: project-bern
#   spec:
#     accessModes: [ReadWriteOnce]
#     resources:
#       requests:
#         storage: 50Mi
#     storageClassName: local-backup
#   ---
# and replace the emptyDir volume:
#   volumes:
#     - name: backup
#       persistentVolumeClaim:
#         claimName: backup-pvc

# if the old Job ran already
kubectl delete -f backup.yaml --ignore-not-found
kubectl apply -f backup.yaml
kubectl -n project-bern get job,pod,pvc
kubectl get pv
```
::

## Question 11: Create Secret and mount into Pod

Create Namespace `secret` and implement the following in it:

1. Create Pod `secret-pod` with image `busybox:1`. It should be kept running by executing `sleep 1d` or something similar
2. Create the existing Secret `/course/11/secret1.yaml` and mount it read-only into the Pod at `/tmp/secret1`
3. Create a new Secret called `secret2` which should contain `user=user1` and `pass=1234`. These entries should be available inside the Pod's container as environment variables `APP_USER` and `APP_PASS`

Documentation: [secret](https://kubernetes.io/docs/concepts/configuration/secret/), [distribute-credentials-secure](https://kubernetes.io/docs/tasks/inject-data-application/distribute-credentials-secure/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
kubectl -n secret get pod secret-pod             # Running
kubectl -n secret exec secret-pod -- ls /tmp/secret1
# user1 1234
kubectl -n secret exec secret-pod -- sh \
  -c 'echo $APP_USER $APP_PASS'
kubectl -n secret get pod secret-pod -o yaml | grep -B2 -A2 readOnly
```
::

::simple-task
---
:tasks: tasks
:name: verify_q11
---
#active
Chưa chấm. Chạy `cka check 11` hoặc nhập `NEXT` bên dưới.

#completed
Question 11 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q11
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 11 sẽ bị dọn sạch, sau đó Question 12 được dựng.

#completed
Đã dọn Question 11. Question 12 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 11
---

```bash
kubectl create ns secret
cp /course/11/secret1.yaml 11_secret1.yaml
vim 11_secret1.yaml                 # metadata.namespace: secret
kubectl create -f 11_secret1.yaml
kubectl -n secret create secret generic secret2 \
  --from-literal=user=user1 --from-literal=pass=1234

kubectl -n secret run secret-pod --image=busybox:1 \
  --dry-run=client -o yaml -- sh -c "sleep 1d" > 11.yaml
vim 11.yaml
#   containers[0]:
#     env:
#     - name: APP_USER
#       valueFrom: {secretKeyRef: {name: secret2, key: user}}
#     - name: APP_PASS
#       valueFrom: {secretKeyRef: {name: secret2, key: pass}}
#     volumeMounts:
#     - name: secret1
#       mountPath: /tmp/secret1
#       readOnly: true
#   volumes:
#   - name: secret1
#     secret:
#       secretName: secret1
kubectl create -f 11.yaml
kubectl -n secret exec secret-pod -- env | grep APP
kubectl -n secret exec secret-pod -- cat /tmp/secret1/halt
```
::

## Question 12: Schedule Pod on Controlplane Nodes

Create a Pod of image `httpd:2-alpine` in Namespace `default`.

1. The Pod should be named `pod1` and the container should be named `pod1-container`.
2. This Pod should only be scheduled on controlplane nodes.
3. Do not add new labels to any nodes.

Documentation: [taint-and-toleration](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/), [assign-pod-node](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# Running on cplane-01
kubectl get pod pod1 -o wide
# pod1-container
kubectl get pod pod1 -o jsonpath='{.spec.containers[0].name}'; echo
kubectl get pod pod1 -o yaml | grep -A6 \
  -E 'tolerations|nodeSelector|affinity'
```
::

::simple-task
---
:tasks: tasks
:name: verify_q12
---
#active
Chưa chấm. Chạy `cka check 12` hoặc nhập `NEXT` bên dưới.

#completed
Question 12 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q12
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 12 sẽ bị dọn sạch, sau đó Question 13 được dựng.

#completed
Đã dọn Question 12. Question 13 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 12
---

```bash
kubectl get node
kubectl describe node controlplane | grep Taint -A1
kubectl get node controlplane --show-labels

kubectl run pod1 --image=httpd:2-alpine --dry-run=client -o yaml \
  > 12.yaml
vim 12.yaml
#   containers[0].name: pod1-container
#   tolerations:
#   - effect: NoSchedule
#     key: node-role.kubernetes.io/control-plane
#   nodeSelector:
#     node-role.kubernetes.io/control-plane: ""
kubectl create -f 12.yaml
kubectl get pod pod1 -o wide          # NODE controlplane
```
::

## Question 13: Multi Containers and Pod shared Volume

Create a Pod with multiple containers named `multi-container-playground` in Namespace `default`:

1. It should have a volume attached and mounted into each container. The volume shouldn't be persisted or shared with other Pods
2. Container `c1` with image `nginx:1-alpine` should have the name of the node where its Pod is running, available as environment variable `MY_NODE_NAME`
3. Container `c2` with image `busybox:1` should write the output of the date command every second in the shared volume into file `date.log`. You can use `while true; do date >> /your/vol/path/date.log; sleep 1; done` for this.
4. Container `c3` with image `busybox:1` should constantly write the content of file `date.log` from the shared volume to stdout. You can use `tail -f /your/vol/path/date.log` for this.

Note: Check the logs of container `c3` to confirm correct setup

Documentation: [communicate-containers-same-pod-shared-volume](https://kubernetes.io/docs/tasks/access-application-cluster/communicate-containers-same-pod-shared-volume/), [environment-variable-expose-pod-information](https://kubernetes.io/docs/tasks/inject-data-application/environment-variable-expose-pod-information/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
kubectl get pod multi-container-playground       # READY 3/3
kubectl exec multi-container-playground -c c1 -- env \
  | grep MY_NODE_NAME
# date lines, one per second
kubectl logs multi-container-playground -c c3 --tail=3
```
::

::simple-task
---
:tasks: tasks
:name: verify_q13
---
#active
Chưa chấm. Chạy `cka check 13` hoặc nhập `NEXT` bên dưới.

#completed
Question 13 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q13
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 13 sẽ bị dọn sạch, sau đó Question 14 được dựng.

#completed
Đã dọn Question 13. Question 14 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 13
---

```bash
kubectl run multi-container-playground --image=nginx:1-alpine \
  --dry-run=client -o yaml > 13.yaml
cat > 13.yaml <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: multi-container-playground
  name: multi-container-playground
spec:
  containers:
  - image: nginx:1-alpine
    name: c1
    env:
    - name: MY_NODE_NAME
      valueFrom:
        fieldRef:
          fieldPath: spec.nodeName
    volumeMounts:
    - name: vol
      mountPath: /vol
  - image: busybox:1
    name: c2
    command: ["sh", "-c", "while true; do date >> /vol/date.log; sleep 1; done"]
    volumeMounts:
    - name: vol
      mountPath: /vol
  - image: busybox:1
    name: c3
    command: ["sh", "-c", "tail -f /vol/date.log"]
    volumeMounts:
    - name: vol
      mountPath: /vol
  volumes:
  - name: vol
    emptyDir: {}
EOF
kubectl create -f 13.yaml
kubectl get pod multi-container-playground
kubectl exec multi-container-playground -c c1 -- env | grep MY
kubectl logs multi-container-playground -c c3
```
::

## Question 14: Find out Cluster Information

You're asked to find out the following information about the cluster:

1. How many controlplane nodes are available?
2. How many worker nodes (non controlplane nodes) are available?
3. What is the Service CIDR?
4. Which Networking (or CNI Plugin) is configured and where is its config file?
5. Which suffix will static pods have that run on the controlplane node?

Write your answers into file `/course/14/cluster-info`, structured like this:

```bash
1: [ANSWER]
2: [ANSWER]
3: [ANSWER]
4: [ANSWER]
5: [ANSWER]
```

Documentation: [networking](https://kubernetes.io/docs/concepts/cluster-administration/networking/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
cat /course/14/cluster-info
# count controlplanes / workers
kubectl get nodes
grep service-cluster-ip-range /etc/kubernetes/manifests/kube-apiserver.yaml
ls /etc/cni/net.d/                                # CNI config file
# static Pod suffix: -cplane-01
kubectl -n kube-system get pods | grep cplane-01
```
::

::simple-task
---
:tasks: tasks
:name: verify_q14
---
#active
Chưa chấm. Chạy `cka check 14` hoặc nhập `NEXT` bên dưới.

#completed
Question 14 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q14
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 14 sẽ bị dọn sạch, sau đó Question 15 được dựng.

#completed
Đã dọn Question 14. Question 15 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 14
---

```bash
kubectl get node                     # 1 controlplane, 2 workers
# --service-cluster-ip-range
grep range /etc/kubernetes/manifests/kube-apiserver.yaml
ls /etc/cni/net.d/                   # e.g. 10-flannel.conflist
cat /etc/cni/net.d/10-flannel.conflist

cat > /course/14/cluster-info <<'EOF'
1: 1
2: 2
3: 10.96.0.0/12
4: Flannel, /etc/cni/net.d/10-flannel.conflist
5: -cplane-01
EOF
# use the values YOUR cluster shows (Service CIDR, CNI config file)
```
::

## Question 15: Cluster Event Logging

1. Write a kubectl command into `/course/15/cluster_events.sh` which shows the latest events in the whole cluster, ordered by time (`metadata.creationTimestamp`)
2. Delete the `kube-proxy` Pod and write the events this caused into `/course/15/pod_kill.log` on the controlplane
3. Manually kill the containerd container of the `kube-proxy` Pod and write the events into `/course/15/container_kill.log`

Documentation: [quick-reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/), [crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
cat /course/15/cluster_events.sh \
  && bash /course/15/cluster_events.sh | tail -5
head -5 /course/15/pod_kill.log /course/15/container_kill.log
```
::

::simple-task
---
:tasks: tasks
:name: verify_q15
---
#active
Chưa chấm. Chạy `cka check 15` hoặc nhập `NEXT` bên dưới.

#completed
Question 15 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q15
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 15 sẽ bị dọn sạch, sau đó Question 16 được dựng.

#completed
Đã dọn Question 15. Question 16 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 15
---

```bash
echo 'kubectl get events -A --sort-by=.metadata.creationTimestamp' \
  > /course/15/cluster_events.sh
sh /course/15/cluster_events.sh

# the kube-proxy Pod that runs on the controlplane node
kubectl -n kube-system get pod -o wide | grep kube-proxy
POD=kube-proxy-xxxxx                 # the one on cplane-01
kubectl -n kube-system delete pod "$POD"
sh /course/15/cluster_events.sh | tail -20
sh /course/15/cluster_events.sh | grep kube-proxy | tail \
  > /course/15/pod_kill.log

# kill the kube-proxy container on cplane-01
crictl ps | grep kube-proxy
crictl rm --force "$(crictl ps --name kube-proxy -q | sed -n 1p)"
crictl ps | grep kube-proxy          # a new container is started
sh /course/15/cluster_events.sh | tail -5 \
  > /course/15/container_kill.log
```
::

## Question 16: Namespaces and API Resources

1. Write the names of all namespaced Kubernetes resources (like Pod, Secret, ConfigMap...) into `/course/16/resources.txt`.
2. Find the `project-*` Namespace with the highest number of Roles defined in it and write its name and amount of Roles into `/course/16/crowded-namespace.txt`.

Documentation: [quick-reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/), [namespaces](https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# same count
wc -l /course/16/resources.txt; kubectl api-resources --namespaced \
  -o name | wc -l
cat /course/16/crowded-namespace.txt
for ns in $(kubectl get ns -o name | grep project- | cut -d/ \
  -f2); do echo "$ns $(kubectl -n $ns get role --no-headers 2>/dev/null | wc -l)"; done
```
::

::simple-task
---
:tasks: tasks
:name: verify_q16
---
#active
Chưa chấm. Chạy `cka check 16` hoặc nhập `NEXT` bên dưới.

#completed
Question 16 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q16
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 16 sẽ bị dọn sạch, sau đó Question 17 được dựng.

#completed
Đã dọn Question 16. Question 17 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 16
---

```bash
kubectl api-resources --namespaced -o name \
  > /course/16/resources.txt

for ns in $(kubectl get ns -o name | grep project- | cut -d/ \
  -f2); do
  echo "$ns $(kubectl -n $ns get role --no-headers 2>/dev/null | wc -l)"
done
echo "project-miami with 300 roles" \
  > /course/16/crowded-namespace.txt
```
::

## Question 17: Operator, CRDs, RBAC, Kustomize

There is Kustomize config available at `/course/17/operator`.

It installs an operator which works with different CRDs.

It has been deployed like this:

```bash
kubectl kustomize /course/17/operator/prod | kubectl apply -f -
```

Perform the following changes in the Kustomize base config:

1. The operator needs to list certain CRDs. Check the logs to find out which ones and adjust the permissions for Role `operator-role`
2. Add a new Student resource called `student4` with any name and description
3. Deploy your Kustomize config changes to prod.

Documentation: [rbac](https://kubernetes.io/docs/reference/access-authn-authz/rbac/), [kustomization](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/), [custom-resources](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# no more "forbidden" errors
kubectl -n operator-prod logs deploy/operator --tail=5
kubectl -n operator-prod get role operator-role -o yaml | grep \
  -A8 rules
# student4 is there
kubectl -n operator-prod get students
```
::

::simple-task
---
:tasks: tasks
:name: verify_q17
---
#active
Chưa chấm. Chạy `cka check 17` hoặc nhập `NEXT` bên dưới.

#completed
Question 17 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q17
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 17 sẽ bị dọn sạch, sau đó bài thi kết thúc.

#completed
Đã dọn Question 17. Bạn đã làm hết 17 câu.
::

::hint-box
---
:summary: Lời giải Question 17
---

```bash
cd /course/17/operator
kubectl kustomize base
kubectl kustomize prod
# Forbidden: cannot list students / classes
kubectl -n operator-prod logs deploy/operator

kubectl -n operator-prod create role operator-role --verb list \
  --resource student --resource class -o yaml --dry-run=client
vim base/rbac.yaml
#   rules:
#   - apiGroups:
#     - education.killer.sh
#     resources:
#     - students
#     - classes
#     verbs:
#     - list

vim base/students.yaml
#   ---
#   apiVersion: education.killer.sh/v1
#   kind: Student
#   metadata:
#     name: student4
#   spec:
#     name: Some Name
#     description: Some Description

kubectl kustomize /course/17/operator/prod | kubectl apply -f -
kubectl -n operator-prod get student
kubectl -n operator-prod logs deploy/operator --tail=10
```
::
