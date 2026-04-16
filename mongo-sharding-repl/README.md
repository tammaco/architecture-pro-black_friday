# Шардирования и репликация в MongoDB

1. Модификация compose.yaml таким образом, чтобы реализовать репликацию.

Конфигурации блока *configSrv* остаётся прежней.

Вместо 2-х шардов нужно добавить 6, так как для каждого шарда по условию 2 реплики. Первые 3 шарда объединить в 1 replica set (**shard1**), остальные в другой (**shard2**).

Добавление 1-го шарда *shard1-1* на порт **27018**:
```yaml
shard1-1:
    image: mongo:latest
    container_name: shard1-1
    restart: always
    ports:
      - "27018:27018"
    networks:
      app-network:
        ipv4_address: 173.17.0.9
    volumes:
      - shard1-1-data:/data/db
    command:
      [
        "--shardsvr",
        "--replSet",
        "shard1", 
        "--bind_ip_all",
        "--port",
        "27018"
      ]
    healthcheck:
      test: [ "CMD", "mongosh", "--eval", "db.adminCommand('ping')" ]
      interval: 5s
      start_period: 10s
```

Добавление 2-го шарда *shard1-2* на порт **27028**:
```yaml
shard1-2:
    image: mongo:latest
    container_name: shard1-2
    restart: always
    ports:
      - "27028:27018"
    networks:
      app-network:
        ipv4_address: 173.17.0.19
    volumes:
      - shard1-2-data:/data/db
    command:
      [
        "--shardsvr",
        "--replSet",
        "shard1", 
        "--bind_ip_all",
        "--port",
        "27018"
      ]
    healthcheck:
      test: [ "CMD", "mongosh", "--eval", "db.adminCommand('ping')" ]
      interval: 5s
      start_period: 10s
```

Добавление 3-го шарда *shard1-3* на порт **27038**:
```yaml
shard1-3:
    image: mongo:latest
    container_name: shard1-3
    restart: always
    ports:
      - "27038:27018"
    networks:
      app-network:
        ipv4_address: 173.17.0.29
    volumes:
      - shard1-3-data:/data/db
    command:
      [
        "--shardsvr",
        "--replSet",
        "shard1", 
        "--bind_ip_all",
        "--port",
        "27018"
      ]
    healthcheck:
      test: [ "CMD", "mongosh", "--eval", "db.adminCommand('ping')" ]
      interval: 5s
      start_period: 10s
```

Добавление 4-го шарда *shard2-1* на порт **27019**:
```yaml
shard2-1:
    image: mongo:latest
    container_name: shard2-1
    restart: always
    ports:
      - "27019:27019"
    networks:
      app-network:
        ipv4_address: 173.17.0.8
    volumes:
      - shard2-1-data:/data/db
    command:
      [
        "--shardsvr", 
        "--replSet",
        "shard2", 
        "--bind_ip_all", 
        "--port",
        "27019"
      ]
    healthcheck:
      test: [ "CMD", "mongosh", "--eval", "db.adminCommand('ping')" ]
      interval: 5s
      start_period: 10s
```

Добавление 5-го шарда *shard2-2* на порт **27029**:
```yaml
shard2-2:
    image: mongo:latest
    container_name: shard2-2
    restart: always
    ports:
      - "27029:27019"
    networks:
      app-network:
        ipv4_address: 173.17.0.18
    volumes:
      - shard2-2-data:/data/db
    command:
      [
        "--shardsvr", 
        "--replSet",
        "shard2", 
        "--bind_ip_all", 
        "--port",
        "27019"
      ]
    healthcheck:
      test: [ "CMD", "mongosh", "--eval", "db.adminCommand('ping')" ]
      interval: 5s
      start_period: 10s
```

Добавление 6-го шарда *shard2-3* на порт **27039**:
```yaml
shard2-3:
    image: mongo:latest
    container_name: shard2-3
    restart: always
    ports:
      - "27039:27019"
    networks:
      app-network:
        ipv4_address: 173.17.0.28
    volumes:
      - shard2-3-data:/data/db
    command:
      [
        "--shardsvr", 
        "--replSet",
        "shard2", 
        "--bind_ip_all", 
        "--port",
        "27019"
      ]
    healthcheck:
      test: [ "CMD", "mongosh", "--eval", "db.adminCommand('ping')" ]
      interval: 5s
      start_period: 10s
```

Для роутера *mongos_router* добавить зависимости:
```yaml
 depends_on:
      - configSrv
      - shard1-1
      - shard1-2
      - shard1-3
      - shard2-1
      - shard2-2
      - shard2-3
```

Для приложения изменить только название на *mongo-sharding-repl* 

Изменить блок *volumes*
```yaml
volumes:
  config-data:
  shard1-1-data:
  shard1-2-data:
  shard1-3-data:
  shard2-1-data:
  shard2-2-data:
  shard2-3-data:
```

Удалить предыдущую версию контенеров при необходимости:
```
docker compose down -v
```

Запуск контейнеров в docker

```
docker compose up -d
```

2. Инициализация 

Перейти в папку со скриптами 

```powershell
cd scripts
```

Запустить скприт полной инициализации в **powershell**.
При инициализации replica set (2 и 3 шаги) первая нода (shard1-1 и shard2-1) становится Primary, остальные — Secondary.

```powershell
 .\init.ps1
```

Дождаться выполнения.
Общее кол-во документов и на шардах будет выведено:

```
=== 5. insert data ===
total: 1000
=== 6. check shard1 ===
shard1: 492
=== 7. check shard2 ===
shard2: 508
```