#!/bin/bash

###
# Инициализируем бд
###
composeFile="mongo-sharding-repl.yaml"

echo -e "Init rs shard1"

docker-compose -f $composeFile exec -T shard11 mongosh --port 27018 << EOF
try {rs.config()}
catch (err) {
  rs.initiate(
   {
      _id: "shard1",
      version: 1,
      members: [
         { _id: 0, host : "shard11:27018" },
         { _id: 1, host : "shard12:27028" },
         { _id: 2, host : "shard13:27038" },
      ]
   }
)}
EOF

echo -e "Init rs shard2"

docker-compose -f $composeFile exec -T shard21 mongosh --port 27016 << EOF
try {rs.config()}
catch (err) {
rs.initiate(
   {
      _id: "shard2",
      version: 1,
      members: [
         { _id: 0, host : "shard21:27016" },
         { _id: 1, host : "shard22:27026" },
         { _id: 2, host : "shard23:27036" },
      ]
   }
)}
EOF

echo -e "Init rs config_server"

docker-compose -f $composeFile exec -T config1 mongosh --port 27019 << EOF
try {rs.config()}
catch (err) {
rs.initiate(
   {
      _id: "config_server",
      version: 1,
      members: [
         { _id: 0, host : "config1:27019" },
         { _id: 1, host : "config2:27029" },
         { _id: 2, host : "config3:27039" },
      ]
   }
)}
EOF

echo ""
echo "Add shards"
sleep 20

docker-compose -f $composeFile exec -T router1 mongosh --port 27017 << EOF
sh.addShard("shard1/shard11:27018,shard12:27028,shard13:27038")
sh.addShard("shard2/shard21:27016,shard22:27026,shard23:27036")
sh.enableSharding("somedb")
sh.shardCollection("somedb.helloDoc", { "name" : "hashed" } )

use somedb
for(var i = 0; i < 1000; i++) db.helloDoc.insertOne({age:i, name:"ly"+i})
EOF

