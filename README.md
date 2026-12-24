# 🚀 내가 만든 웹사이트를 인터넷에 올려 누구나 쓰게 하기

## 🗂️ 미션 소개

VPC부터 직접 만들어 EC2의 웹 서버를 인터넷에 공개한다. HTTP는 모두에게, SSH는 내 IP에만 열고 IAM 권한도 실습에 필요한 만큼만 준다.

## 📌 진행 상태

구축·확인·정리 스크립트와 아키텍처 그림이 준비되어 있다. 스크립트의 실행 순서와 정리 순서는 모의 실행으로 확인했고, **실제 AWS에서는 아직 실행하지 않았다.**

- [ ] IAM 사용자 생성과 정책 연결
- [ ] 구축 후 외부 접속 화면을 `docs/images/external-access.png`로 저장
- [ ] `docs/troubleshooting.md`에 1건 이상 기록
- [ ] 정리 후 `docs/cleanup-checklist.md` 작성

## 🗂️ 외부 접속 검증

- 선택한 방식: **(B)** `GET http://<공인 IP>/health` → `200 OK`, 본문 `OK`
- 접속 주소: (실습 후 입력. 정리하면 더는 접속되지 않는다)
- 화면: `docs/images/external-access.png` (직접 캡처)

## 🗂️ 아키텍처

![아키텍처](docs/architecture.png)

외부 요청은 **인터넷 게이트웨이 → 라우트 테이블이 연결된 퍼블릭 서브넷 → 보안 그룹 → EC2의 Nginx** 순서로 도달한다.

## 🗂️ 실행 방법

### 1. IAM 사용자

콘솔에서 정책을 만들고 `iam/policy.json`을 붙여 넣는다. 새 사용자에 이 정책만 연결한다. 관리자 권한은 주지 않는다.

### 2. 구축

CloudShell이나 내 컴퓨터(`aws configure`로 로그인)에서 실행한다. CloudShell에서는 내 IP를 자동으로 알 수 없으므로 `MY_IP`를 직접 준다. CloudShell을 쓰려면 사용자에 `AWSCloudShellFullAccess`도 필요하다.

```bash
bash scripts/01_network.sh                 # CloudShell: MY_IP=<내 공인 IP> bash scripts/01_network.sh
bash scripts/02_instance.sh                # 이때부터 비용이 생길 수 있다
bash scripts/03_verify.sh                  # 요구사항 확인 출력
```

만든 자원의 ID는 `resources.env`에 저장된다. 정리할 때 필요하므로 지우지 않는다.

### 3. 정리 (반드시)

```bash
bash scripts/99_cleanup.sh
```

목록을 보여 주고 `delete`를 입력해야 지운다. 끝나면 남은 자원을 다시 조회한다.

콘솔에서 직접 만들어도 된다. 스크립트의 주석이 각 단계의 이유를 설명한다.

## 🗂️ 폴더 구조

```text
a3-2
├── app/                       # 서버 초기 설정, 보너스용 Dockerfile
├── docs/
│   ├── architecture.png       # 산출물 1 (원본: architecture.dot)
│   ├── troubleshooting.md     # 산출물 3
│   ├── cleanup-checklist.md   # 산출물 4
│   ├── bonus.md               # HTTPS, Docker 안내
│   └── images/                # 산출물 2: 접속 화면
├── iam/policy.json            # 최소 권한 정책
└── scripts/                   # 01 네트워크, 02 서버, 03 확인, 99 정리
```

## 🗂️ 평가 때 설명할 내용

**Q. VPC, 서브넷, 라우트 테이블, 인터넷 게이트웨이의 역할은?**

VPC는 나만의 네트워크 공간, 서브넷은 그 안의 구역, 라우트 테이블은 목적지별 길 안내, 인터넷 게이트웨이는 외부로 나가는 문이다. `0.0.0.0/0 → 인터넷 게이트웨이` 경로가 있어야 퍼블릭 서브넷이 된다.

**Q. 외부 요청이 서버에 도달하려면 무엇이 필요한가?**

네 가지가 모두 맞아야 한다: 인스턴스의 공인 IP, 인터넷 게이트웨이로 가는 경로, 80번을 허용한 보안 그룹, 80번에서 기다리는 웹 서버.

**Q. 보안 그룹과 IAM의 차이는?**

보안 그룹은 **서버로 들어오는 네트워크 통신**을, IAM은 **AWS 자원을 만들고 지우는 권한**을 다룬다. 보안 그룹을 열어도 AWS 권한이 생기지 않고, IAM 권한이 있어도 막힌 포트로는 접속할 수 없다.

**Q. 최소 권한을 어떻게 적용했는가?**

`iam/policy.json`은 서울 리전의 EC2·네트워크 작업만 허용하고, 인스턴스는 micro 유형만 만들 수 있다. S3나 RDS 권한은 없다.

**Q. 비용이 생기는 요인과 정리 순서는?**

실행 중인 인스턴스, EBS 볼륨, 공인 IPv4 주소가 대표적이다. 다른 자원이 쓰고 있으면 지울 수 없으므로 인스턴스 → 보안 그룹·라우트 테이블 → 게이트웨이 → 서브넷 → VPC 순서로 지운다. 최신 요금은 AWS 요금 페이지에서 확인한다.

## 🗂️ AI 활용

코드, 스크립트, 문서의 초안을 AI(Claude)로 작성했다. 제출 전에 직접 실행하고 이해한 내용으로 고친다.
