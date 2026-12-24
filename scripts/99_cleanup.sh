#!/usr/bin/env bash
# resources.env에 적힌 자원만 의존 관계의 역순으로 지우고, 남은 것이 없는지 다시 조회한다.
# 중간에 실패하면 원인을 해결하고 다시 실행한다. 이미 지운 자원은 건너뛴다.
# shellcheck source=scripts/common.sh
. "$(dirname "$0")/common.sh"
[ -f "$STATE" ] || die "$STATE 가 없습니다. 지울 자원을 알 수 없으니 콘솔에서 Project=$PROJECT 태그로 찾아 직접 지우세요."
cat "$STATE"
read -rp "위 자원을 모두 삭제합니다. 되돌릴 수 없습니다. 계속하려면 delete 를 입력하세요: " answer
[ "$answer" = delete ] || die "중단했습니다."

try() {  # 이미 없는 자원(NotFound)은 성공으로 본다
    local output
    if output=$("$@" 2>&1); then return 0; fi
    if [[ $output == *NotFound* || $output == *NotAttached* ]]; then echo "  이미 없음: $3"; return 0; fi
    die "$output"
}
if [ -n "${INSTANCE_ID:-}" ]; then
    try aws ec2 terminate-instances --instance-ids "$INSTANCE_ID"
    echo "인스턴스 종료를 기다립니다."; aws ec2 wait instance-terminated --instance-ids "$INSTANCE_ID"
fi
[ -z "${SG_ID:-}" ] || try aws ec2 delete-security-group --group-id "$SG_ID"
[ -z "${RTB_ASSOC_ID:-}" ] || try aws ec2 disassociate-route-table --association-id "$RTB_ASSOC_ID"
[ -z "${RTB_ID:-}" ] || try aws ec2 delete-route-table --route-table-id "$RTB_ID"
if [ -n "${IGW_ID:-}" ]; then
    try aws ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID"
    try aws ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID"
fi
[ -z "${SUBNET_ID:-}" ] || try aws ec2 delete-subnet --subnet-id "$SUBNET_ID"
[ -z "${VPC_ID:-}" ] || try aws ec2 delete-vpc --vpc-id "$VPC_ID"
if [ -n "${KEY_NAME:-}" ]; then
    try aws ec2 delete-key-pair --key-name "$KEY_NAME"
    rm -f "$KEY_FILE"
fi

echo; echo "===== 정리 후 다시 조회: $(date '+%F %T') ====="
filter="Name=tag:Project,Values=$PROJECT"
show() { printf '\n$ %s\n' "$*"; "$@"; }
show aws ec2 describe-instances --filters "$filter" --query 'Reservations[].Instances[].{id:InstanceId,state:State.Name}' --output text
show aws ec2 describe-volumes --filters "$filter" --query 'Volumes[].VolumeId' --output text
show aws ec2 describe-addresses --query 'Addresses[].PublicIp' --output text
show aws ec2 describe-internet-gateways --filters "$filter" --query 'InternetGateways[].InternetGatewayId' --output text
show aws ec2 describe-nat-gateways --filter Name=state,Values=pending,available --query 'NatGateways[].NatGatewayId' --output text
show aws ec2 describe-vpcs --filters "$filter" --query 'Vpcs[].VpcId' --output text
mv "$STATE" "resources-deleted-$(date +%Y%m%d-%H%M%S).env"
echo; echo "인스턴스는 한동안 terminated로 보입니다. 나머지가 비어 있으면 정리된 것입니다. 하루 뒤 Billing도 확인하세요."
