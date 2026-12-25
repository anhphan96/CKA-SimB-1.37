# CKA Simulator B (Kubernetes 1.37) – Practice Labs

Bộ lab tự luyện dựng lại **17 câu** của *Killer.sh CKA Simulator B – Kubernetes 1.37*,
theo đúng cấu trúc của repo [CKA-PREP-2025-v2](https://github.com/markdjones82/CKA-PREP-2025-v2)
(và bộ anh em [CKA-SimA-1.37](https://github.com/anhphan96/CKA-SimA-1.37)).
Chạy trên **Killercoda CKA playground** (controlplane + node01) hoặc cluster kubeadm của bạn.

Mỗi câu nằm trong một thư mục riêng:

| File | Mục đích |
|---|---|
| `LabSetUp.bash` | Dựng môi trường cho câu hỏi |
| `Questions.bash` | Đề bài (giữ nội dung Simulator, có ghi chú khi phải điều chỉnh cho Killercoda) |
| `SolutionNotes.bash` | Lời giải từng bước |
| `validate.bash` | Tự chấm, in `PASS`/`FAIL` cho từng tiêu chí |
| `cleanup.bash` | Dọn tài nguyên, khôi phục cấu hình đã đổi |

> Chạy tất cả script bằng **root trên controlplane** (Killercoda mặc định là root).

---

## Danh sách câu hỏi

| # | Thư mục | Chủ đề | Ghi chú |
|---|---|---|---|
| 1 | Question-1-DNS-FQDN-Headless-Service | DNS FQDN, headless Service, ConfigMap | |
| 2 | Question-2-Static-Pod-Service | Static Pod + NodePort Service | |
| 3 | Question-3-Kubelet-Client-Server-Cert | Issuer / Extended Key Usage của cert kubelet | đọc cert trên node01 qua ssh |
| 4 | Question-4-Pod-Ready-If-Service-Reachable | readinessProbe / livenessProbe | |
| 5 | Question-5-Kubectl-Sorting | `kubectl --sort-by` | |
| 6 | Question-6-Fix-Kubelet | Sửa kubelet hỏng | ⚠️ setup làm hỏng kubelet trên controlplane, nên làm **cuối cùng** |
| 7 | Question-7-Etcd-Operations | etcd snapshot save / restore | tự tải `etcdctl`/`etcdutl` nếu chưa có |
| 8 | Question-8-Controlplane-Information | Cách các thành phần control plane chạy | |
| 9 | Question-9-Kill-Scheduler-Manual-Scheduling | Tắt scheduler, gán `nodeName` thủ công | ⚠️ tạm dừng kube-scheduler |
| 10 | Question-10-PV-PVC-Dynamic-Provisioning | StorageClass, PVC, Job backup | |
| 11 | Question-11-Secret-Mount-Into-Pod | Secret dạng volume + env | |
| 12 | Question-12-Schedule-Pod-On-Controlplane | toleration + nodeSelector | |
| 13 | Question-13-Multi-Containers-Shared-Volume | Multi-container, emptyDir, env `spec.nodeName` | |
| 14 | Question-14-Cluster-Information | Số node, Service CIDR, CNI, hậu tố static pod | đáp án tính động theo cluster |
| 15 | Question-15-Cluster-Event-Logging | Events, xóa pod kube-proxy / container | Killercoda không có kube-proxy → dùng `cilium-envoy` |
| 16 | Question-16-Namespaces-API-Resources | `kubectl api-resources --namespaced`, đếm Role | |
| 17 | Question-17-Operator-CRDs-RBAC-Kustomize | Kustomize base/prod, CRD, RBAC operator | |

Tên host trong Simulator được đổi thành `controlplane` / `node01` của Killercoda.
Đường dẫn `/course/N/...` giữ nguyên như Simulator.

---

## Cách dùng

### 1. Đưa repo lên Killercoda

Mở [Killercoda CKA playground](https://killercoda.com/playgrounds/scenario/cka), trong terminal chạy:

```bash
git clone https://github.com/anhphan96/CKA-SimB-1.37.git ~/CKA-SimB-1.37
cd ~/CKA-SimB-1.37
chmod +x scripts/*.sh */*.bash tests/*.sh
```

> Mọi lệnh ở các bước sau đều chạy trong thư mục `~/CKA-SimB-1.37`.

Hoặc dùng lệnh một dòng: tự clone vào `~/CKA-SimB-1.37` (nếu chưa có) rồi dựng luôn câu 5:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/anhphan96/CKA-SimB-1.37/main/scripts/setup_question.sh) 5
cd ~/CKA-SimB-1.37
```

### 2. Làm bài

```bash
scripts/run-question.sh 5             # dựng lab + in đề
cat Question-5-*/SolutionNotes.bash   # xem gợi ý khi cần
scripts/validate-question.sh 5        # chấm điểm
scripts/cleanup-question.sh 5         # dọn dẹp
```

Chấm hoặc dọn tất cả:

```bash
scripts/validate-question.sh all
scripts/cleanup-question.sh all
```

`validate.bash` trả về exit code `0` khi mọi tiêu chí đều PASS.

---

## Lưu ý

- **Q6** sửa drop-in `10-kubeadm.conf` cho kubelet trỏ sai binary rồi dừng kubelet. Trong lúc làm, node controlplane sẽ `NotReady`.
  `cleanup.bash` khôi phục file gốc (bản sao lưu ở `/root/.cka-sima/`).
- **Q9** dừng kube-scheduler (chuyển manifest ra khỏi `/etc/kubernetes/manifests`). Pod mới sẽ Pending cho tới khi bạn bật lại scheduler.
  Không làm câu khác giữa chừng.
- **Q7** cần `etcdctl`/`etcdutl`. Nếu máy chưa có, setup tải đúng bản theo version etcd từ GitHub release.
- **Killercoda dùng Cilium với kube-proxy replacement** (không có kube-proxy). Q15 tự chọn DaemonSet `kube-proxy` nếu có,
  nếu không thì dùng `cilium-envoy`. Tên pod mục tiêu được ghi vào `/root/.cka-sima/q15-target`.
- **Q14** tính đáp án từ chính cluster (số node, Service CIDR, file cấu hình CNI), không cố định giá trị của Simulator.
- Trạng thái nội bộ được lưu ở `/root/.cka-sima/`.
- Đề bài, lời giải và tiêu chí chấm được dựng lại từ đề Simulator B. Đây là tài liệu luyện tập, không phải đề thi thật.

## Làm như một bài thi (lệnh `cka`)

`scripts/cka` cho phép làm lần lượt từng câu: mỗi lần chuyển câu, câu cũ được dọn sạch rồi câu mới mới được dựng
(tutorial trên iximiuz Labs dùng lệnh này).

```bash
ln -sf "$PWD/scripts/cka" /usr/local/bin/cka
cka goto 1         # dựng câu 1
cka check 1        # chấm câu 1
cka next           # dọn câu hiện tại, dựng câu tiếp theo
cka goto 5         # nhảy tới câu bất kỳ (dọn câu hiện tại trước)
cka status         # câu đang dựng + các câu đã PASS
cka solution 5     # xem lời giải
```

Tutorial cho iximiuz Labs (playground `k8s-omni`: `cplane-01`, `node-01`, `node-02`) nằm trong thư mục [`iximiuz/`](iximiuz/).

## Self-test (kiểm tra cả bộ đề)

`tests/run-selftest.sh` chạy cho từng câu: setup → lời giải mẫu (`tests/auto-solve.sh`) → validate,
rồi ghi kết quả vào `/root/report.txt` (log chi tiết ở `/root/logs/`).

```bash
tests/run-selftest.sh "1 2 3 4 5 7 8 10 11 12 13 14 15 16 17 9 6"
cat /root/report.txt
```

Kết quả đã test trên Killercoda CKA playground (v1.37.1, Cilium, 25/12/2026): **17/17 câu PASS**, mọi `cleanup.bash` trả về 0.

## Thứ tự gợi ý

1 → 5, 7, 8, 10 → 17, rồi **9**, cuối cùng **6**.
