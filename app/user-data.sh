#!/bin/bash
# 인스턴스가 처음 켜질 때 root로 한 번 실행된다. 로그: /var/log/cloud-init-output.log
set -euxo pipefail
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx
cat > /var/www/html/index.html <<'HTML'
<!doctype html>
<html lang="ko">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Hello Cloud</title>
<h1>Hello Cloud</h1>
<p>내가 만든 VPC 안의 EC2에서 보내는 페이지입니다.</p>
</html>
HTML
cat > /etc/nginx/sites-available/default <<'NGINX'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    root /var/www/html;
    index index.html;
    server_tokens off;

    location / {
        try_files $uri $uri/ =404;
    }

    location = /health {
        default_type text/plain;
        return 200 "OK\n";
    }
}
NGINX
nginx -t
systemctl enable nginx
systemctl restart nginx
