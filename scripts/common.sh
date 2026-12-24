# shellcheck shell=bash
# 공통 설정. 만든 자원의 ID는 바로 resources.env에 적어 중간에 실패해도 정리할 수 있게 한다.
set -euo pipefail
export AWS_DEFAULT_REGION=ap-northeast-2 AWS_PAGER=""
PROJECT=a3-2-web
STATE=resources.env
KEY_FILE=$HOME/.ssh/$PROJECT.pem
cd "$(dirname "${BASH_SOURCE[0]}")/.."
die() { echo "[오류] $*" >&2; exit 1; }
command -v aws >/dev/null || die "AWS CLI가 없습니다. https://aws.amazon.com/cli/ 에서 설치하세요."
# shellcheck disable=SC1090
[ ! -f "$STATE" ] || . "./$STATE"
save() { printf '%s=%s\n' "$1" "$2" >> "$STATE"; printf -v "$1" '%s' "$2"; echo "  $1 = $2"; }
tags() { echo "ResourceType=$1,Tags=[{Key=Name,Value=$PROJECT},{Key=Project,Value=$PROJECT}]"; }
