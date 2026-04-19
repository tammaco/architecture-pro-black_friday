# Кеширование, шардирования и репликация в MongoDB

Для организации кэширования будет достаточно добавить 2 узла - главный для чтения и записи и реплики для копирования.

1. Модификация compose.yaml таким образом, чтобы реализовать кэширование.

Конфигурации блоков *configSrv*, всех шардов и *mongos_router* остаётся прежней.
Перед блоком приложения нужно добавить 2 узла для кэша.

Добавление главного узла *redis-master* на порт **6379**:
```yaml
redis-master:
  image: "redis:latest"
  container_name: redis-master
    restart: always
    ports:
      - "6379:6379"
    networks:
      app-network:
        ipv4_address: 173.17.0.5
    volumes:
      - redis-master-data:/data
    command: redis-server --appendonly yes --requirepass masterpassword
```

Добавление реплики *redis-replica* на порт **6380**:
```yaml
redis-replica:
  image: "redis:latest"
  container_name: redis-replica
    restart: always
    ports:
      - "6380:6379"
    networks:
      app-network:
        ipv4_address: 173.17.0.4
    volumes:
      - redis-replica-data:/data
    command: redis-server --appendonly yes --replicaof redis-master 6379 --masterauth masterpassword --requirepass replicapassword
    depends_on:
      - redis-master
```

Для приложения изменить название на *sharding-repl-cache* и добавить переменную среды для redis:
```yaml
sharding-repl-cache:
    container_name: sharding-repl-cache
    build: 
      context: api_app
      dockerfile: Dockerfile
    depends_on:
      - mongos_router
    ports:
      - 8080:8080
    networks:
      app-network:
        ipv4_address: 173.17.0.6
    environment:
      MONGODB_URL: "mongodb://mongos_router:27020"
      MONGODB_DATABASE_NAME: "somedb"
      REDIS_URL: "redis://redis-master:6379"
```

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
  redis-master-data:
  redis-replica-data:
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

```powershell
 .\init.ps1
```

Дождаться выполнения.

Для проверки работы кэша запустить несколько раз вывод пользователей:

curl -X 'GET' \
  'http://localhost:8080/helloDoc/users' \
  -H 'accept: application/json'

