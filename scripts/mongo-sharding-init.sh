#!/bin/bash

###
# Инициализируем бд
###
composeFile="mongo-sharding.yaml"

echo "INIT Replicaset"

docker-compose -f $composeFile exec -T shard1 mongosh --port 27018 << EOF
try {rs.config()}
catch (err) {
rs.initiate(
   {
      _id: "shard1",
      version: 1,
      members: [
         { _id: 0, host : "shard1:27018" },
      ]
   }
)}
EOF

docker-compose -f $composeFile exec -T shard2 mongosh --port 27020 << EOF
try {rs.config()}
catch (err) {
rs.initiate(
   {
      _id: "shard2",
      version: 1,
      members: [
         { _id: 0, host : "shard2:27020" },
      ]
   }
)}
EOF

docker-compose -f $composeFile exec -T config mongosh --port 27019 << EOF
try {rs.config()}
catch (err) {
rs.initiate(
   {
      _id: "config_server",
      version: 1,
      members: [
         { _id: 0, host : "config:27019" },
      ]
   }
)}
EOF

echo ""
echo "Add shards"
sleep 20

docker-compose -f $composeFile exec -T router mongosh << EOF
sh.addShard("shard1/shard1:27018")
sh.addShard("shard2/shard2:27020")
sh.enableSharding("somedb")
sh.shardCollection("somedb.helloDoc", { "name" : "hashed" } )

use somedb
for(var i = 0; i < 1000; i++) db.helloDoc.insertOne({age:i, name:"ly"+i})
EOF

