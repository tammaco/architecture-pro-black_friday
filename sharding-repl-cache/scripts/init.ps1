Write-Host "=== 1. init configSrv ==="
docker compose exec configSrv mongosh --port 27017 --eval "rs.initiate({ _id: 'config_server', configsvr: true, members: [{ _id: 0, host: 'configSrv:27017' }] })"

Start-Sleep -Seconds 5

Write-Host "=== 2. init shard1 replica set ==="
docker compose exec shard1-1 mongosh --port 27018 --eval "
rs.initiate({
  _id: 'shard1',
  members: [
    { _id: 0, host: 'shard1-1:27018' },
    { _id: 1, host: 'shard1-2:27018' },
    { _id: 2, host: 'shard1-3:27018' }
  ]
})"

Start-Sleep -Seconds 5

Write-Host "=== 3. init shard2 replica set ==="
docker compose exec shard2-1 mongosh --port 27019 --eval "
rs.initiate({
  _id: 'shard2',
  members: [
    { _id: 0, host: 'shard2-1:27019' },
    { _id: 1, host: 'shard2-2:27019' },
    { _id: 2, host: 'shard2-3:27019' }
  ]
})"

Start-Sleep -Seconds 10

Write-Host "=== 4. add shards ==="
docker compose exec mongos_router mongosh --port 27020 --eval "
sh.addShard('shard1/shard1-1:27018,shard1-2:27018,shard1-3:27018');
sh.addShard('shard2/shard2-1:27019,shard2-2:27019,shard2-3:27019');
sh.enableSharding('somedb');
sh.shardCollection('somedb.helloDoc', { 'name': 'hashed' });
"

Start-Sleep -Seconds 3

Write-Host "=== 5. insert data ==="
docker compose exec mongos_router mongosh --port 27020 --eval "
db = db.getSiblingDB('somedb');
for(var i = 0; i < 1000; i++) { db.helloDoc.insertOne({age: i, name: 'ly' + i}); }
print('total: ' + db.helloDoc.countDocuments());
"

Write-Host "=== 6. check shard1 ==="
docker compose exec shard1-1 mongosh --port 27018 --eval "db = db.getSiblingDB('somedb'); print('shard1: ' + db.helloDoc.countDocuments());"

Write-Host "=== 7. check shard2 ==="
docker compose exec shard2-1 mongosh --port 27019 --eval "db = db.getSiblingDB('somedb'); print('shard2: ' + db.helloDoc.countDocuments());"

Write-Host "=== 8. check redis ==="
Write-Host "redis-master:"
docker compose exec redis-master redis-cli -a masterpassword INFO replication
Write-Host "redis-replica:"
docker compose exec redis-replica redis-cli -a replicapassword INFO replication