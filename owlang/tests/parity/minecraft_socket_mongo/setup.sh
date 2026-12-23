#!/bin/bash
# A MongoDB server on its usual port, once per container.
pgrep -x mongod >/dev/null && exit
mkdir -p /tmp/mongo-data
mongod --dbpath /tmp/mongo-data --bind_ip 127.0.0.1 --fork --logpath /tmp/mongod.log
