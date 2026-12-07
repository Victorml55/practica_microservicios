#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
set -a; source .env; set +a
kubectl -n tienda delete secret tienda-secrets --ignore-not-found
kubectl -n tienda create secret generic tienda-secrets \
  --from-literal=JWT_SECRET="$JWT_SECRET" \
  --from-literal=INTERNAL_KEY="$INTERNAL_KEY" \
  --from-literal=POSTGRES_USER="$POSTGRES_USER" \
  --from-literal=POSTGRES_PASSWORD="$POSTGRES_PASSWORD" \
  --from-literal=DB_USER="$POSTGRES_USER" \
  --from-literal=DB_PASSWORD="$POSTGRES_PASSWORD" \
  --from-literal=MONGO_INITDB_ROOT_USERNAME="$MONGO_INITDB_ROOT_USERNAME" \
  --from-literal=MONGO_INITDB_ROOT_PASSWORD="$MONGO_INITDB_ROOT_PASSWORD" \
  --from-literal=MONGO_URL="mongodb://$MONGO_INITDB_ROOT_USERNAME:$MONGO_INITDB_ROOT_PASSWORD@mongo:27017"
