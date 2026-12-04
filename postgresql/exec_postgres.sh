#!/bin/bash

# Si queremos externalizar el archivo .env y tener solo uno
docker-compose --env-file ../.env up -d