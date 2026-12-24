#!/usr/bin/env bash
# 요구사항의 확인 명령을 실행해 명령과 출력 원문을 보여 준다.
# shellcheck source=scripts/common.sh
. "$(dirname "$0")/common.sh"
[ -n "${PUBLIC_IP:-}" ] || die "scripts/02_instance.sh를 먼저 실행하세요."
show() { printf '\n$ %s\n' "$*"; "$@" || echo "(종료 코드 $?)"; }
remote() { show ssh -i "$KEY_FILE" -o StrictHostKeyChecking=accept-new "ubuntu@$PUBLIC_IP" "$@"; }
show aws ec2 describe-route-tables --route-table-ids "$RTB_ID" --query 'RouteTables[0].Routes' --output table
show aws ec2 describe-security-groups --group-ids "$SG_ID" --query 'SecurityGroups[0].IpPermissions[].{port:FromPort,to:ToPort,source:IpRanges[0].CidrIp}' --output table
remote systemctl is-active nginx
remote curl -sI http://localhost
remote curl -sI https://example.com
show curl -i "http://$PUBLIC_IP/health"
