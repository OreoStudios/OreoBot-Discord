#!/bin/bash
# A RabbitMQ server on its usual port, once per container.
rabbitmqctl -q status >/dev/null 2>&1 && exit
(rabbitmq-server >/tmp/rabbitmq.log 2>&1 &)
for _ in $(seq 60); do rabbitmqctl -q await_startup >/dev/null 2>&1 && exit; sleep 1; done
exit 1
