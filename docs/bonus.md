# 보너스 과제 안내

보너스는 두 가지를 모두 끝내야 인정된다. 정리하기 전에 한다.

## 1. HTTPS

1. 가진 도메인이나 무료 서브도메인의 A 레코드를 인스턴스의 공인 IP로 연결한다.
2. 보안 그룹에 443을 추가한다. (resources.env의 값을 쓰려면 먼저 `source resources.env`)

   ```bash
   aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 443 --cidr 0.0.0.0/0 --region ap-northeast-2
   ```

3. 인스턴스에서 `/etc/nginx/sites-available/default`의 `listen` 아래에 `server_name <도메인>;`을 넣고 인증서를 받는다.

   ```bash
   sudo nginx -t && sudo systemctl reload nginx
   sudo apt install -y certbot python3-certbot-nginx
   sudo certbot --nginx -d <도메인>
   curl -I https://<도메인>/health
   ```

## 2. Docker

이미 80번을 쓰는 Nginx를 멈춰야 컨테이너가 같은 포트를 쓸 수 있다. HTTPS 증빙을 먼저 남긴다.

```bash
scp -i ~/.ssh/a3-2-web.pem -r app ubuntu@<공인 IP>:~/app     # 내 컴퓨터에서
sudo apt install -y docker.io                                 # 아래부터 인스턴스에서
sudo systemctl disable --now nginx
sudo docker build -t hello-web ~/app
sudo docker run -d --name web --restart unless-stopped -p 80:80 hello-web
sudo docker ps
curl -i http://localhost/health
```

| 항목 | 내용 |
| --- | --- |
| 이미지 | `hello-web` (`nginx:stable-alpine` 기반) |
| 포트 매핑 | 인스턴스 80 → 컨테이너 80 |
| 증빙 1 | `docs/images/docker-ps.png` (직접 캡처) |
| 증빙 2 | `docs/images/docker-external.png` (직접 캡처) |
