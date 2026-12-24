#!/usr/bin/env bash
# VPC → 서브넷 → 인터넷 게이트웨이 → 라우팅 → 보안 그룹을 만든다.
# shellcheck source=scripts/common.sh
. "$(dirname "$0")/common.sh"
[ ! -e "$STATE" ] || die "$STATE 가 이미 있습니다. 이전 실습을 scripts/99_cleanup.sh로 먼저 정리하세요."

arn=$(aws sts get-caller-identity --query Arn --output text)
[[ $arn != *:root ]] || die "루트 계정입니다. 실습용 IAM 사용자로 로그인하세요."
echo "계정: $arn"

# SSH는 지금 내 공인 IP 하나(/32)에서만 허용한다
my_ip=${MY_IP:-$(curl -fsS --max-time 10 https://checkip.amazonaws.com)}
[[ $my_ip =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || die "내 IP를 확인하지 못했습니다. MY_IP=x.x.x.x 를 앞에 붙여 실행하세요."

echo "네트워크를 만듭니다."
save VPC_ID "$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --tag-specifications "$(tags vpc)" --query Vpc.VpcId --output text)"
aws ec2 wait vpc-available --vpc-ids "$VPC_ID"
save SUBNET_ID "$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 10.0.1.0/24 --tag-specifications "$(tags subnet)" --query Subnet.SubnetId --output text)"
aws ec2 modify-subnet-attribute --subnet-id "$SUBNET_ID" --map-public-ip-on-launch
save IGW_ID "$(aws ec2 create-internet-gateway --tag-specifications "$(tags internet-gateway)" --query InternetGateway.InternetGatewayId --output text)"
aws ec2 attach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID"
save RTB_ID "$(aws ec2 create-route-table --vpc-id "$VPC_ID" --tag-specifications "$(tags route-table)" --query RouteTable.RouteTableId --output text)"
# 이 경로 한 줄이 서브넷을 '퍼블릭'으로 만든다
aws ec2 create-route --route-table-id "$RTB_ID" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" > /dev/null
save RTB_ASSOC_ID "$(aws ec2 associate-route-table --route-table-id "$RTB_ID" --subnet-id "$SUBNET_ID" --query AssociationId --output text)"

echo "보안 그룹을 만듭니다. HTTP는 모두에게, SSH는 $my_ip 에만 엽니다."
save SG_ID "$(aws ec2 create-security-group --group-name "$PROJECT" --description "HTTP from anywhere, SSH from my IP" --vpc-id "$VPC_ID" --tag-specifications "$(tags security-group)" --query GroupId --output text)"
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 80 --cidr 0.0.0.0/0 > /dev/null
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 22 --cidr "$my_ip/32" > /dev/null
echo "완료. 다음: bash scripts/02_instance.sh"
