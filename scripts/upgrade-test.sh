#!/usr/bin/env bash
# Upgrade-path test:
#
#   baseline DB : migrations from git tag v0.1.0, then seed data
#   upgraded DB : baseline, then every migration added after the tag
#   fresh DB    : every current migration from an empty database
#
# Checks that (a) data created on the baseline survives the upgrade, (b) the
# upgraded schema is byte-for-byte identical to a fresh install, (c) the full
# pgTAP suite passes on the upgraded database.
#
# Connection: PGHOST/PGPORT/PGUSER/PGPASSWORD. The script creates and drops
# databases named maida_upgrade_*_test, so it refuses non-test database names.
# Set KEEP_UPGRADE_DB=1 to keep them for debugging.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BASELINE_TAG="${BASELINE_TAG:-v0.1.0}"
export PGHOST="${PGHOST:-/tmp/pgdata}"
export PGPORT="${PGPORT:-55432}"
export PGUSER="${PGUSER:-postgres}"
DB_BASE="maida_upgrade_base_test"
DB_HEAD="maida_upgrade_head_test"
DB_FRESH="maida_upgrade_fresh_test"

for db in "$DB_BASE" "$DB_HEAD" "$DB_FRESH"; do
    case "$db" in
        *_test) ;;
        *) echo "refusing unsafe database name: $db" >&2; exit 2 ;;
    esac
done

if ! git rev-parse -q --verify "refs/tags/$BASELINE_TAG" >/dev/null; then
    echo "missing baseline tag $BASELINE_TAG" >&2
    echo "create it on the foundation commit before running the upgrade test" >&2
    exit 2
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/maida-upgrade.XXXXXX")"
cleanup() {
    rm -rf "$WORK"
    if [[ "${KEEP_UPGRADE_DB:-0}" != "1" ]]; then
        for db in "$DB_BASE" "$DB_HEAD" "$DB_FRESH"; do
            psql -d postgres -q -c "drop database if exists $db" >/dev/null 2>&1 || true
        done
    fi
}
trap cleanup EXIT

reset_db() {
    local db="$1"
    psql -d postgres -q -v ON_ERROR_STOP=1 \
        -c "drop database if exists $db" \
        -c "create database $db"
    psql -d "$db" -q -v ON_ERROR_STOP=1 -f scripts/sql/bootstrap-supabase-shim.sql
}

apply_dir() {
    local db="$1" dir="$2"
    while IFS= read -r file; do
        echo "  applying $(basename "$file")"
        psql -d "$db" -q -v ON_ERROR_STOP=1 -f "$file"
    done < <(find "$dir" -maxdepth 1 -type f -name '*.sql' | sort)
}

echo "==> extracting baseline $BASELINE_TAG"
mkdir -p "$WORK/baseline"
git archive "$BASELINE_TAG" supabase/migrations scripts/sql \
    | tar -x -C "$WORK/baseline"

echo "==> baseline database ($BASELINE_TAG)"
reset_db "$DB_BASE"
apply_dir "$DB_BASE" "$WORK/baseline/supabase/migrations"
psql -d "$DB_BASE" -q -v ON_ERROR_STOP=1 -f supabase/seed.sql

echo "==> upgraded database ($BASELINE_TAG -> HEAD)"
reset_db "$DB_HEAD"
apply_dir "$DB_HEAD" "$WORK/baseline/supabase/migrations"
psql -d "$DB_HEAD" -q -v ON_ERROR_STOP=1 -f supabase/seed.sql

new_migrations=0
while IFS= read -r file; do
    name="$(basename "$file")"
    if [[ ! -f "$WORK/baseline/supabase/migrations/$name" ]]; then
        new_migrations=$((new_migrations + 1))
        echo "  upgrading with $name"
        psql -d "$DB_HEAD" -q -v ON_ERROR_STOP=1 -f "$file"
    fi
done < <(find supabase/migrations -maxdepth 1 -type f -name '*.sql' | sort)

echo "==> fresh database (all current migrations)"
reset_db "$DB_FRESH"
apply_dir "$DB_FRESH" supabase/migrations

echo "==> checking baseline data survived $new_migrations new migration(s)"
psql -d "$DB_HEAD" -q -v ON_ERROR_STOP=1 <<'SQL'
do $$
declare
    v_members integer;
    v_admins integer;
begin
    select count(*) into v_members from public.members;
    select count(*) into v_admins
    from public.staff_roles where role = 'admin';

    if v_members < 1 then
        raise exception 'upgrade lost baseline members';
    end if;
    if v_admins < 1 then
        raise exception 'upgrade lost the seeded admin role';
    end if;
    if (select count(*) from public.check_balances_internal()) <> 0 then
        raise exception 'check_balances_internal() is not clean after upgrade';
    end if;
end
$$;
SQL

echo "==> comparing upgraded and fresh schema dumps"
pg_dump -d "$DB_HEAD" --schema-only --no-owner --no-privileges \
    | grep -v -e '^--' -e '^\\restrict' -e '^\\unrestrict' | sed '/^$/d' > "$WORK/head.sql"
pg_dump -d "$DB_FRESH" --schema-only --no-owner --no-privileges \
    | grep -v -e '^--' -e '^\\restrict' -e '^\\unrestrict' | sed '/^$/d' > "$WORK/fresh.sql"

if ! diff -u "$WORK/fresh.sql" "$WORK/head.sql" > "$WORK/schema.diff"; then
    echo "upgraded schema differs from a fresh install:" >&2
    head -200 "$WORK/schema.diff" >&2
    exit 1
fi

echo "==> pgTAP on the upgraded database"
pg_prove -d "$DB_HEAD" supabase/tests/*.sql

echo "upgrade test PASS ($new_migrations new migrations)"
