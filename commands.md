# Конфигурация и команды проверок

Команды собраны по журналу работы. Идентификаторы и IP относятся к стенду 12 декабря. При повторном развёртывании нужно подставить новые значения. Для веб-серверов одинаковые команды сведены в один файл web.sh, который определяет имя через hostname.

## Сеть и ВМ

Сеть hw4-net создана в консоли. Её ID — enp201grbu3seacorcnu. Параметры подсетей приведены в отчёте.

| Группа | ID |
|---|---|
| hw4-probe-sg | enpdgal9pleifkuvr1vp |
| hw4-alb-sg | enpm2ce50kmhns43u393 |
| hw4-web-sg | enp99qkip6ktpgq96eh2 |

Все ВМ использовали standard-v3, Ubuntu 24.04 LTS (ubuntu-2404-lts-oslogin), network-hdd с auto-delete=true и публичный SSH-ключ hw4.pub. У hw4-probe включён NAT IPv4. Веб-серверы подключены только к внутренним подсетям. Для доступа к ним использовался SSH через hw4-probe.

## Параметры балансировщика

```bash
yc alb target-group create hw4-targets \
  --target subnet-name=hw4-subnet-d,ip-address=10.45.0.7 \
  --target subnet-name=hw4-subnet-e,ip-address=10.46.0.33
yc alb backend-group create hw4-backends
yc alb backend-group add-http-backend \
  --backend-group-name hw4-backends --name hw4-http --weight 1 --port 8080 \
  --target-group-id ds7f1a4ntigko5hjq7gv \
  --http-healthcheck timeout=2s,interval=5s,port=8080,path=/health
yc alb http-router create hw4-router
yc alb virtual-host create hw4-host --http-router-name hw4-router
yc alb virtual-host append-http-route hw4-route \
  --http-router-name hw4-router --virtual-host-name hw4-host \
  --prefix-path-match / --backend-group-name hw4-backends
yc alb load-balancer create hw4-alb \
  --network-name hw4-net --security-group-id enpm2ce50kmhns43u393 \
  --location subnet-name=hw4-subnet,zone=ru-central1-a
yc alb load-balancer add-listener hw4-alb \
  --listener-name hw4-listener --http-router-id ds7g5b41o5cnbq9skgi8 \
  --external-ipv4-endpoint port=80
```

## Проверки

Серию запросов выполнил дважды, до остановки и после исключения первой цели из балансировки.

```bash
for i in {1..15}
do
  curl --noproxy '*' -sS --max-time 5 http://89.169.156.232
done
```

Остановка сервиса и получение состояния целей:

```bash
ssh -i ~/.ssh/hw4 -o "ProxyCommand=ssh -i ~/.ssh/hw4 -W %h:%p yc-user@84.201.132.81" \
  yc-user@10.45.0.7 "sudo systemctl stop hw4-web"
yc alb load-balancer target-states hw4-alb \
  --target-group-id ds7f1a4ntigko5hjq7gv \
  --backend-group-id ds7c18n1pn6p2itgueqd --format json
```

Попытка соединиться с работающим вторым сервером напрямую:

```bash
ssh -i ~/.ssh/hw4 yc-user@84.201.132.81 "hostname && curl --connect-timeout 5 http://10.46.0.33:8080"
```
