#!/usr/bin/env bash
# 키페어와 EC2 한 대를 만들고 Nginx가 뜰 때까지 기다린다. 이때부터 비용이 생길 수 있다.
# shellcheck source=scripts/common.sh
. "$(dirname "$0")/common.sh"
[ -n "${SG_ID:-}" ] || die "scripts/01_network.sh를 먼저 실행하세요."
[ -z "${INSTANCE_ID:-}" ] || die "이미 인스턴스가 있습니다: $INSTANCE_ID"

if [ -z "${KEY_NAME:-}" ]; then
    [ ! -e "$KEY_FILE" ] || die "$KEY_FILE 가 이미 있습니다. 다른 곳으로 옮기거나 지우세요."
    mkdir -p "$(dirname "$KEY_FILE")"
    # 비밀 키는 이때 한 번만 받을 수 있다. 만들 때부터 나만 읽게 한다
    (umask 077; aws ec2 create-key-pair --key-name "$PROJECT" --key-type ed25519 --tag-specifications "$(tags key-pair)" --query KeyMaterial --output text > "$KEY_FILE")
    chmod 400 "$KEY_FILE"
    save KEY_NAME "$PROJECT"
fi

# AMI ID는 계속 바뀌므로 Canonical이 공개한 최신 Ubuntu 24.04 값을 조회한다
ami=$(aws ssm get-parameters --names /aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id --query 'Parameters[0].Value' --output text)
[[ $ami == ami-* ]] || die "Ubuntu 이미지를 찾지 못했습니다."
save INSTANCE_ID "$(aws ec2 run-instances --image-id "$ami" --instance-type t3.micro --key-name "$KEY_NAME" \
    --subnet-id "$SUBNET_ID" --security-group-ids "$SG_ID" --user-data file://app/user-data.sh \
    --block-device-mappings 'DeviceName=/dev/sda1,Ebs={VolumeSize=8,VolumeType=gp3,DeleteOnTermination=true}' \
    --metadata-options HttpTokens=required --credit-specification CpuCredits=standard \
    --tag-specifications "$(tags instance)" "$(tags volume)" --query 'Instances[0].InstanceId' --output text)"
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"
save PUBLIC_IP "$(aws ec2 describe-instances --instance-ids "$INSTANCE_ID" --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)"

echo "Nginx 설치를 기다립니다(보통 1~3분)."
for _ in $(seq 60); do
    if curl -fsS --max-time 3 "http://$PUBLIC_IP/health" 2>/dev/null; then
        echo "외부 접속 확인: http://$PUBLIC_IP/  /  http://$PUBLIC_IP/health"
        echo "SSH: ssh -i $KEY_FILE ubuntu@$PUBLIC_IP"
        exit 0
    fi
    sleep 5
done
die "5분 안에 응답이 없습니다. docs/troubleshooting.md의 '요청이 막힌 구간 찾기'를 따라 확인하세요."
