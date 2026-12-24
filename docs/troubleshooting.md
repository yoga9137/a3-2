# 트러블슈팅 보고서

> ⏳ 실제로 겪은 문제를 1건 이상 기록한다. 겪은 문제가 없다면 아래 '안전하게 재현하는 방법'으로 직접 만들어 분석한다.

## 사례 1: (한 줄 요약)

| 단계 | 내용 |
| --- | --- |
| 증상 | |
| 가설 | |
| 검증 (명령과 출력) | |
| 조치 | |
| 결과 | |
| 재발 방지 | |

```text
```

## 안전하게 재현하는 방법

보안 그룹에서 80번 규칙을 지우면 외부 접속만 막히고 SSH는 유지된다.

```bash
source resources.env
aws ec2 revoke-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 80 --cidr 0.0.0.0/0 --region ap-northeast-2
curl -v --max-time 5 "http://$PUBLIC_IP/health"        # 어떤 오류가 나는가?
# 인스턴스 안에서는 어떤가? 이 차이로 막힌 구간을 좁힌다: curl -I http://localhost
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 80 --cidr 0.0.0.0/0 --region ap-northeast-2
```

## 요청이 막힌 구간 찾기

바깥에서 안쪽으로 한 단계씩 확인한다.

| 증상 | 의심할 구간 | 확인 방법 |
| --- | --- | --- |
| 시간 초과(timeout) | 보안 그룹, 라우팅, 공인 IP | 80번 규칙, `0.0.0.0/0 → igw-` 경로, 인스턴스의 공인 IP |
| 바로 거절(connection refused) | 서버까지는 도달, 웹 서버가 꺼짐 | `systemctl status nginx`, `ss -tlnp` |
| 403 / 404 | Nginx는 응답, 파일이나 설정 문제 | `sudo tail /var/log/nginx/error.log`, `sudo nginx -t` |
| SSH만 시간 초과 | 내 IP가 바뀜 | 22번 규칙의 허용 주소와 현재 IP 비교 |
| 설치가 안 됨 | user-data 실패, 아웃바운드 차단 | `sudo tail -50 /var/log/cloud-init-output.log`, `curl https://example.com` |
| `UnauthorizedOperation` | IAM 정책 | 오류에 나온 작업 이름이 `iam/policy.json`에 있는지 |
