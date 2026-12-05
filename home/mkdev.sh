#!/bin/bash

set -euo pipefail

# Datenbankname aus dem ersten Argument
if [ $# -lt 1 ]; then
  echo "Verwendung: $0 <name>" >&2
  exit 1
fi

NAME="$1"
DIR="./sites/$1.tdoescher.dev"
URL="https://$1.tdoescher.dev"

# Nur Buchstaben, Ziffern und Unterstrich erlauben (verhindert SQL-Injection)
if [[ ! "$NAME" =~ ^[a-z]+$ ]]; then
  echo "🆘 Fehler: Ungültiger Name '$NAME', erlaubt sind nur kleinbuchstaben." >&2
  exit 1
fi

# .env aus dem Verzeichnis des Skripts laden
if [ ! -f ".env" ]; then
  echo "🆘 Fehler: .env nicht gefunden." >&2
  exit 1
fi
set -a; source .env; set +a

# Datenbank erstellen
mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" -e "CREATE DATABASE IF NOT EXISTS \`$NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
echo "✅ Datenbank '$NAME' ist bereit."

# Contao Installieren
mkdir $DIR; cd $DIR
composer create-project contao/managed-edition . 5.7.* --no-scripts
composer uninstall contao/calendar-bundle contao/comments-bundle contao/faq-bundle contao/listing-bundle contao/news-bundle contao/newsletter-bundle --no-scripts
composer require tdoescher/cokiban-bundle tdoescher/flex-bundle tdoescher/googlemaps-bundle tdoescher/svguse-bundle numero2/contao-proper-filenames oneup/contao-sentry-bundle
echo "DATABASE_URL=mysql://$DB_USER:$(jq -rn --arg v "$DB_PASS" '$v|@uri')@$DB_HOST:3306/$NAME" >> .env.local
php bin/console contao:migrate --no-interaction --with-deletes --no-backup
php bin/console contao:user:create --username="$CONTAO_USER" --name="$CONTAO_NAME" --email="$CONTAO_EMAIL" --password="$CONTAO_PASS" --admin --no-interaction
echo "✅ Contao '$URL' ist bereit."
