#!/usr/bin/env node
/**
 * Maida SACCO regression suite.
 *
 * Three layers:
 *   1. Concurrency: parallel purchase requests and confirmations, plus a race
 *      between two confirmations of the same request.
 *   2. Randomized property test: 500 mixed operations through the public RPCs.
 *   3. Independent recomputation: rebuild share_state, holdings, snapshots and
 *      balances from the append-only ledgers with BigInt arithmetic in Node,
 *      without asking PostgreSQL for the aggregates it is expected to prove.
 *
 * The database must be disposable. The runner refuses to touch a database whose
 * name does not end in `_test` unless ALLOW_NON_TEST_DB=1 is set. It truncates
 * transactional data and recreates its own fixtures, so never point it at a
 * database you care about.
 *
 * Connection: PGHOST, PGPORT, PGUSER, PGPASSWORD, PGDATABASE.
 * Seed:       REGRESSION_SEED (default 20261202), REGRESSION_OPS (default 500).
 */

import assert from 'node:assert/strict';
import process from 'node:process';
import pg from 'pg';

const connection = {
    host: process.env.PGHOST ?? '/tmp/pgdata',
    port: Number(process.env.PGPORT ?? 55432),
    user: process.env.PGUSER ?? 'postgres',
    database: process.env.PGDATABASE ?? 'maida_test',
    ...(process.env.PGPASSWORD ? { password: process.env.PGPASSWORD } : {}),
};

if (!/_test$/.test(connection.database) && process.env.ALLOW_NON_TEST_DB !== '1') {
    console.error(
        `refusing to run against database "${connection.database}": ` +
        'name must end in _test or ALLOW_NON_TEST_DB=1 must be set',
    );
    process.exit(2);
}

const pool = new pg.Pool({ ...connection, max: 24 });
pool.on('error', (error) => {
    console.error('idle postgres client error', error);
});

// ---------------------------------------------------------------------------
// Fixtures and deterministic identifiers
// ---------------------------------------------------------------------------

const uuid = (prefix, n) =>
    `${prefix}-0000-4000-8000-${n.toString(16).padStart(12, '0')}`;

const MEMBERS = Array.from({ length: 10 }, (_, index) => {
    const n = index + 1;
    return {
        id: uuid('a0000000', n),
        name: `Regression Member ${n}`,
        phone: `2519111100${String(n).padStart(2, '0')}`,
        email: `reg-member-${n}@maida.test`,
        verified: true,
    };
});

const STAFF = {
    secretary: {
        id: uuid('b0000000', 1),
        name: 'Regression Secretary',
        phone: '251922220001',
        email: 'reg-secretary@maida.test',
        role: 'secretary',
    },
    treasurer: {
        id: uuid('b0000000', 2),
        name: 'Regression Treasurer',
        phone: '251922220002',
        email: 'reg-treasurer@maida.test',
        role: 'treasurer',
    },
    chair: {
        id: uuid('b0000000', 3),
        name: 'Regression Board Chair',
        phone: '251922220003',
        email: 'reg-chair@maida.test',
        role: 'board_chair',
    },
    admin: {
        id: uuid('b0000000', 4),
        name: 'Regression Admin',
        phone: '251922220004',
        email: 'reg-admin@maida.test',
        role: 'admin',
    },
    control: {
        id: uuid('b0000000', 5),
        name: 'Regression Control Committee',
        phone: '251922220005',
        email: 'reg-control@maida.test',
        role: 'control_committee',
    },
};

const UNVERIFIED = {
    id: uuid('c0000000', 1),
    name: 'Regression Draft Member',
    phone: '251933330001',
    email: 'reg-draft@maida.test',
    verified: false,
};

const ALL_USERS = [...MEMBERS, ...Object.values(STAFF), UNVERIFIED];
const ALL_IDS = ALL_USERS.map((user) => user.id);

// ---------------------------------------------------------------------------
// Deterministic RNG and UUIDs
// ---------------------------------------------------------------------------

function mulberry32(seed) {
    let a = seed >>> 0;
    return () => {
        a |= 0;
        a = (a + 0x6d2b79f5) | 0;
        let t = Math.imul(a ^ (a >>> 15), 1 | a);
        t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
}

const rand = mulberry32(Number(process.env.REGRESSION_SEED ?? 20261202));
const pick = (items) => items[Math.floor(rand() * items.length)];
const between = (min, max) => min + Math.floor(rand() * (max - min + 1));

let uuidCounter = 0;
function nextKey() {
    uuidCounter += 1;
    return uuid('d0000000', uuidCounter);
}

// ---------------------------------------------------------------------------
// Money helpers. All arithmetic below is integer cents; no floats.
// ---------------------------------------------------------------------------

function cents(value) {
    const text = String(value ?? '0').trim();
    const negative = text.startsWith('-');
    const unsigned = negative ? text.slice(1) : text;
    const [whole, fraction = ''] = unsigned.split('.');
    const padded = (fraction + '00').slice(0, 2);
    const result = BigInt(whole || '0') * 100n + BigInt(padded);
    return negative ? -result : result;
}

function money(value) {
    const negative = value < 0n;
    const unsigned = negative ? -value : value;
    const whole = unsigned / 100n;
    const fraction = (unsigned % 100n).toString().padStart(2, '0');
    return `${negative ? '-' : ''}${whole}.${fraction}`;
}

/** confirm_share_purchase prices at the live state, not the request snapshot. */
async function livePrice() {
    const row = (await query(
        `select sold_shares, offer_price, current_share_value
         from public.share_state where id = 1`,
    )).rows[0];
    return Number(row.sold_shares) === 0
        ? row.offer_price
        : row.current_share_value;
}

/** Half away from zero, matching PostgreSQL round(numeric, 2). */
function roundDiv(numerator, denominator) {
    assert.notEqual(denominator, 0n, 'division by zero in NAV recomputation');
    const quotient = numerator / denominator;
    const remainder = numerator % denominator;
    if (remainder === 0n) return quotient;
    const absolute = remainder < 0n ? -remainder : remainder;
    if (absolute * 2n >= denominator) {
        return quotient + (numerator < 0n ? -1n : 1n);
    }
    return quotient;
}

// ---------------------------------------------------------------------------
// Database helpers
// ---------------------------------------------------------------------------

async function query(sql, params = []) {
    return pool.query(sql, params);
}

async function asRole(role, userId, callback) {
    const client = await pool.connect();
    try {
        await client.query('begin');
        await client.query(`set local role ${role}`);
        if (userId) {
            await client.query(
                "select set_config('request.jwt.claim.sub', $1, true)",
                [userId],
            );
        }
        const result = await callback(client);
        await client.query('commit');
        return result;
    } catch (error) {
        try {
            await client.query('rollback');
        } catch {
            /* the connection may already be gone */
        }
        throw error;
    } finally {
        client.release();
    }
}

async function rpc(userId, sql, params = []) {
    return asRole('authenticated', userId, async (client) => {
        const result = await client.query(sql, params);
        return result.rows[0].result;
    });
}

// ---------------------------------------------------------------------------
// Reset and fixtures
// ---------------------------------------------------------------------------

async function resetDatabase() {
    await query(`
        truncate table
            public.api_call_log,
            public.api_rate_limits,
            public.api_clients,
            public.outbox_events,
            public.audit_log,
            public.idempotency_keys,
            public.share_snapshots,
            public.cash_ledger,
            public.share_ledger,
            public.member_holdings,
            public.approvals,
            public.share_requests,
            public.staff_roles
        restart identity cascade
    `);

    await query('delete from auth.users where id = any($1::uuid[])', [ALL_IDS]);

    await query(`
        update public.share_state
        set version = 1,
            authorized_shares = 100000,
            sold_shares = 0,
            offer_price = 100.00,
            pooled_cash = 0,
            sold_value = 0,
            net_other_assets = 0,
            current_share_value = 100.00,
            policy_code = 'nav_v1',
            policy_version = 1,
            updated_at = now()
        where id = 1
    `);

    await query(`
        insert into public.share_snapshots (
            version, as_of, authorized_shares, sold_shares, remaining_shares,
            offer_price, sold_value, remaining_value, pooled_cash,
            net_other_assets, current_share_value, policy_code, policy_version
        )
        select
            s.version, s.updated_at, s.authorized_shares, s.sold_shares,
            s.authorized_shares - s.sold_shares, s.offer_price, s.sold_value,
            (s.authorized_shares - s.sold_shares) * s.offer_price, s.pooled_cash,
            s.net_other_assets, s.current_share_value, s.policy_code, s.policy_version
        from public.share_state as s
        where s.id = 1
    `);

    await query(`
        update public.app_settings
        set value = case key
            when 'offer_price_etb' then '100.00'::jsonb
            when 'authorized_shares' then '100000'::jsonb
            when 'approval_threshold_etb' then '10000.00'::jsonb
            else value
        end
        where key in ('offer_price_etb', 'authorized_shares', 'approval_threshold_etb')
    `);

    for (const user of ALL_USERS) {
        await query(
            `insert into auth.users (
                instance_id, id, aud, role, email, phone,
                raw_app_meta_data, raw_user_meta_data, created_at, updated_at
            ) values (
                '00000000-0000-0000-0000-000000000000', $1,
                'authenticated', 'authenticated', $2, $3,
                '{}'::jsonb, jsonb_build_object('full_name', $4::text), now(), now()
            )`,
            [user.id, user.email, user.phone, user.name],
        );

        await query(
            `update public.members
             set status = $2::public.member_status,
                 full_name = $3,
                 email = $4,
                 town = 'Addis Ababa',
                 occupation = 'Regression harness',
                 id_photo_path = $1::text || '/id.jpg',
                 reviewed_at = case when $2 = 'verified' then now() else null end
             where id = $1`,
            [user.id, user.verified === false ? 'draft' : 'verified', user.name, user.email],
        );
    }

    for (const user of Object.values(STAFF)) {
        await query(
            `insert into public.staff_roles (user_id, role, granted_by)
             values ($1, $2::public.app_role, $3)
             on conflict (user_id, role) do nothing`,
            [user.id, user.role, STAFF.admin.id],
        );
    }
}

// ---------------------------------------------------------------------------
// Assertions and independent recomputation
// ---------------------------------------------------------------------------

function check(condition, message, details) {
    if (!condition) {
        const suffix = details === undefined ? '' : `\n${JSON.stringify(details, null, 2)}`;
        throw new Error(`${message}${suffix}`);
    }
}

const ALLOWED_ERROR = /^(validation_failed|forbidden|not_verified|insufficient_cash|insufficient_remaining_shares):/;

async function checkBalances(label) {
    const rows = await asRole('authenticated', STAFF.control.id, async (client) => {
        const result = await client.query('select * from public.check_balances()');
        return result.rows;
    });
    check(rows.length === 0, `${label}: check_balances() reported imbalances`, rows);
}

/**
 * Rebuild the whole financial state from append-only rows in Node and compare
 * it with share_state, holdings, snapshots and outbox. Nothing here calls a
 * SQL aggregate that could hide a bug in the same aggregate used by the RPCs.
 */
async function verifyFromLedgers(label) {
    const state = (await query('select * from public.share_state where id = 1')).rows[0];
    const shareRows = (await query(
        'select member_id, kind, shares, amount from public.share_ledger order by id',
    )).rows;
    const cashRows = (await query(
        'select direction, amount from public.cash_ledger order by id',
    )).rows;
    const approvals = (await query(
        `select kind, payload
         from public.approvals
         where status = 'approved'
         order by decided_at, id`,
    )).rows;
    const holdings = (await query(
        'select member_id, shares from public.member_holdings',
    )).rows;
    const snapshots = (await query(
        `select version, authorized_shares, sold_shares, remaining_shares,
                offer_price, sold_value, remaining_value, pooled_cash,
                net_other_assets, current_share_value
         from public.share_snapshots
         order by version`,
    )).rows;
    const outbox = (await query(
        'select count(*)::integer as count from public.outbox_events',
    )).rows[0].count;

    let soldShares = 0n;
    let soldValue = 0n;
    const expectedHoldings = new Map();
    for (const row of shareRows) {
        const shares = BigInt(row.shares);
        soldShares += shares;
        soldValue += cents(row.amount);
        expectedHoldings.set(
            row.member_id,
            (expectedHoldings.get(row.member_id) ?? 0n) + shares,
        );
    }

    let pooledCash = 0n;
    for (const row of cashRows) {
        pooledCash += row.direction === 'in' ? cents(row.amount) : -cents(row.amount);
    }

    let authorizedShares = 100000n;
    let offerPrice = 10000n;
    let netOtherAssets = 0n;
    for (const approval of approvals) {
        if (approval.kind === 'offer_price') {
            offerPrice = cents(approval.payload.new_price);
        } else if (approval.kind === 'authorized_shares') {
            authorizedShares += BigInt(approval.payload.additional_shares);
        } else if (approval.kind === 'valuation_adjustment') {
            netOtherAssets += cents(approval.payload.delta);
        }
    }

    const currentShareValue = soldShares === 0n
        ? offerPrice
        : roundDiv(pooledCash + netOtherAssets, soldShares);

    const actualHoldings = new Map(
        holdings.map((row) => [row.member_id, BigInt(row.shares)]),
    );

    check(BigInt(state.sold_shares) === soldShares, `${label}: sold_shares != ledger`, {
        state: state.sold_shares,
        recomputed: soldShares.toString(),
    });
    check(cents(state.sold_value) === soldValue, `${label}: sold_value != ledger`, {
        state: state.sold_value,
        recomputed: money(soldValue),
    });
    check(cents(state.pooled_cash) === pooledCash, `${label}: pooled_cash != cash ledger`, {
        state: state.pooled_cash,
        recomputed: money(pooledCash),
    });
    check(
        BigInt(state.authorized_shares) === authorizedShares,
        `${label}: authorized_shares != approved changes`,
        { state: state.authorized_shares, recomputed: authorizedShares.toString() },
    );
    check(cents(state.offer_price) === offerPrice, `${label}: offer_price != approved price`, {
        state: state.offer_price,
        recomputed: money(offerPrice),
    });
    check(
        cents(state.net_other_assets) === netOtherAssets,
        `${label}: net_other_assets != approved adjustments`,
        { state: state.net_other_assets, recomputed: money(netOtherAssets) },
    );
    check(
        cents(state.current_share_value) === currentShareValue,
        `${label}: current_share_value != independent NAV`,
        { state: state.current_share_value, recomputed: money(currentShareValue) },
    );
    check(
        expectedHoldings.size === actualHoldings.size,
        `${label}: holdings rows != ledger members`,
        { ledger: [...expectedHoldings.keys()], holdings: [...actualHoldings.keys()] },
    );
    for (const [memberId, expected] of expectedHoldings) {
        check(
            actualHoldings.get(memberId) === expected,
            `${label}: holding mismatch for ${memberId}`,
            { expected: expected.toString(), actual: actualHoldings.get(memberId)?.toString() },
        );
    }

    check(
        snapshots.length === Number(state.version),
        `${label}: snapshot count != share_state.version`,
        { snapshots: snapshots.length, version: state.version },
    );
    const latest = snapshots.at(-1);
    check(latest && Number(latest.version) === Number(state.version), `${label}: latest snapshot version mismatch`);
    check(
        BigInt(latest.sold_shares) === soldShares
        && cents(latest.pooled_cash) === pooledCash
        && BigInt(latest.authorized_shares) === authorizedShares
        && cents(latest.offer_price) === offerPrice,
        `${label}: latest snapshot does not match recomputed state`,
    );

    check(
        outbox >= Math.max(0, Number(state.version) - 1),
        `${label}: outbox lost state-change events`,
        { outbox, version: state.version },
    );

    await checkBalances(label);
    return { state, soldShares, pooledCash, currentShareValue };
}

// ---------------------------------------------------------------------------
// 1. Concurrency
// ---------------------------------------------------------------------------

async function concurrencySuite() {
    const sharers = MEMBERS.slice(0, 8);
    const requestKeys = sharers.map(() => nextKey());

    const requests = await Promise.all(
        sharers.map((member, index) => rpc(
            member.id,
            'select public.request_share_purchase($1::bigint, $2::uuid) as result',
            [5, requestKeys[index]],
        )),
    );
    check(
        requests.every((response) => response.status === 'pending'),
        'concurrent purchase requests did not all become pending',
        requests,
    );

    const pending = (await rpc(
        STAFF.secretary.id,
        'select public.list_pending_requests() as result',
    )).items;
    check(pending.length === sharers.length, 'unexpected pending request count', pending);

    const live = await livePrice();
    const confirmations = await Promise.all(
        pending.map((request, index) => rpc(
            STAFF.treasurer.id,
            `select public.confirm_share_purchase(
                $1::uuid, $2::numeric, $3::text, $4::uuid
            ) as result`,
            [
                request.request_id,
                money(BigInt(request.shares) * cents(live)),
                `CONC-${index + 1}`,
                nextKey(),
            ],
        )),
    );
    check(
        confirmations.every((response) => response.status === 'confirmed'),
        'concurrent confirmations did not all succeed',
        confirmations,
    );

    // Two confirmations racing for the same request: exactly one may win.
    const raceMember = MEMBERS[8];
    const raceRequest = await rpc(
        raceMember.id,
        'select public.request_share_purchase($1::bigint, $2::uuid) as result',
        [3, nextKey()],
    );
    const raceRow = (await query(
        `select id, shares from public.share_requests where id = $1`,
        [raceRequest.request_id],
    )).rows[0];
    const raceAmount = money(BigInt(raceRow.shares) * cents(await livePrice()));

    const raceResults = await Promise.allSettled([
        rpc(STAFF.treasurer.id,
            'select public.confirm_share_purchase($1::uuid,$2::numeric,$3,$4::uuid) as result',
            [raceRow.id, raceAmount, 'RACE-A', nextKey()]),
        rpc(STAFF.treasurer.id,
            'select public.confirm_share_purchase($1::uuid,$2::numeric,$3,$4::uuid) as result',
            [raceRow.id, raceAmount, 'RACE-B', nextKey()]),
    ]);
    const raceWins = raceResults.filter((result) => result.status === 'fulfilled');
    const raceLosses = raceResults.filter((result) => result.status === 'rejected');
    check(raceWins.length === 1, 'exactly one racing confirmation should win', raceResults);
    check(raceLosses.length === 1, 'exactly one racing confirmation should lose', raceResults);
    check(
        ALLOWED_ERROR.test(raceLosses[0].reason.message),
        'race loser should fail with a contract error prefix',
        raceLosses[0].reason.message,
    );

    const result = await verifyFromLedgers('after concurrency suite');
    check(
        result.soldShares === 43n,
        'concurrency suite should have sold 8 * 5 + 3 shares',
        { soldShares: result.soldShares.toString() },
    );
    check(
        result.pooledCash === 4300_00n,
        'concurrency suite cash does not match 43 shares at launch price',
        { pooledCash: money(result.pooledCash) },
    );

    // Idempotent replay returns the identical payload and does not double issue.
    const beforeVersion = Number(result.state.version);
    const replay = await rpc(
        sharers[0].id,
        'select public.request_share_purchase($1::bigint, $2::uuid) as result',
        [5, requestKeys[0]],
    );
    check(replay.request_id === requests[0].request_id, 'idempotent replay changed request id');
    const afterState = (await query('select version from public.share_state where id = 1')).rows[0];
    check(
        Number(afterState.version) === beforeVersion,
        'idempotent replay advanced share_state.version',
    );

    console.log('ok 1 - concurrency and idempotent replay');
}

// ---------------------------------------------------------------------------
// 2. Randomized operations
// ---------------------------------------------------------------------------

const operationStats = new Map();
const errorSamples = [];

function record(name, outcome) {
    const stats = operationStats.get(name) ?? { ok: 0, skipped: 0, failed: 0 };
    stats[outcome] += 1;
    operationStats.set(name, stats);
}

async function runRandomizedOperation(name, callback) {
    try {
        const outcome = await callback();
        record(name, outcome === 'skip' ? 'skipped' : 'ok');
    } catch (error) {
        if (!ALLOWED_ERROR.test(error.message)) throw error;
        if (errorSamples.length < 5) {
            errorSamples.push({ operation: name, message: error.message });
        }
        record(name, 'failed');
    }
}

async function randomPurchase() {
    const member = pick(MEMBERS);
    const shares = between(1, 30);
    await rpc(
        member.id,
        'select public.request_share_purchase($1::bigint, $2::uuid) as result',
        [shares, nextKey()],
    );
}

async function randomConfirm() {
    const pending = (await query(
        `select id, shares from public.share_requests
         where kind = 'purchase' and status = 'pending'
         order by created_at, id
         limit 100`,
    )).rows;
    if (pending.length === 0) return 'skip';
    const request = pick(pending);
    const amount = money(BigInt(request.shares) * cents(await livePrice()));
    await rpc(
        STAFF.treasurer.id,
        'select public.confirm_share_purchase($1::uuid,$2::numeric,$3,$4::uuid) as result',
        [request.id, amount, `RND-${uuidCounter + 1}`, nextKey()],
    );
}

async function randomReject() {
    const pending = (await query(
        `select id from public.share_requests
         where kind = 'purchase' and status = 'pending'
         order by created_at, id limit 100`,
    )).rows;
    if (pending.length === 0) return 'skip';
    await rpc(
        STAFF.secretary.id,
        'select public.reject_share_request($1::uuid, $2) as result',
        [pick(pending).id, 'Randomized rejection'],
    );
}

async function randomRedeem() {
    const holdings = (await query(
        'select member_id, shares from public.member_holdings where shares > 0',
    )).rows;
    if (holdings.length === 0) return 'skip';
    const holding = pick(holdings);
    const shares = between(1, Math.min(8, Number(holding.shares)));
    const request = await rpc(
        STAFF.treasurer.id,
        'select public.redeem_shares($1::uuid,$2::bigint,$3::uuid) as result',
        [holding.member_id, shares, nextKey()],
    );
    await rpc(
        STAFF.chair.id,
        'select public.approve_pending($1::uuid) as result',
        [request.approval_id],
    );
}

async function randomCashIn() {
    const amount = between(100, 5000) + 0.25;
    await rpc(
        STAFF.treasurer.id,
        `select public.post_cash_entry(
            $1::public.cash_category, $2::public.cash_direction,
            $3::numeric, $4, $5::uuid
        ) as result`,
        [pick(['deposit', 'income']), 'in', amount.toFixed(2), 'Random inflow', nextKey()],
    );
}

async function randomCashOut() {
    const state = (await query('select pooled_cash from public.share_state where id = 1')).rows[0];
    const available = cents(state.pooled_cash);
    if (available < 100_00n) return 'skip';

    const overThreshold = rand() < 0.2 && available > 16000_00n;
    const amount = overThreshold
        ? between(10001, Math.min(15000, Number(available / 100n)))
        : between(100, Math.min(5000, Number(available / 100n)));

    const response = await rpc(
        STAFF.treasurer.id,
        `select public.post_cash_entry(
            $1::public.cash_category, $2::public.cash_direction,
            $3::numeric, $4, $5::uuid
        ) as result`,
        [pick(['expense', 'withdrawal']), 'out', `${amount}.00`, 'Random outflow', nextKey()],
    );
    if (response.status === 'pending_approval') {
        await rpc(
            STAFF.chair.id,
            'select public.approve_pending($1::uuid) as result',
            [response.approval_id],
        );
    }
}

async function randomPriceChange() {
    const price = (between(50, 200) + rand()).toFixed(2);
    const request = await rpc(
        STAFF.chair.id,
        'select public.set_offer_price($1::numeric, $2) as result',
        [price, 'Randomized price review'],
    );
    if (request.status === 'pending') {
        await rpc(
            STAFF.admin.id,
            'select public.approve_pending($1::uuid) as result',
            [request.approval_id],
        );
    }
}

async function randomAuthorizedIncrease() {
    const request = await rpc(
        STAFF.admin.id,
        'select public.increase_authorized_shares($1::bigint, $2) as result',
        [between(1000, 5000), 'Randomized authorized-share review'],
    );
    if (request.status === 'pending') {
        await rpc(
            STAFF.chair.id,
            'select public.approve_pending($1::uuid) as result',
            [request.approval_id],
        );
    }
}

async function randomValuation() {
    let delta = between(-5000, 5000);
    if (delta === 0) delta = 100;
    const request = await rpc(
        STAFF.chair.id,
        'select public.post_valuation_adjustment($1::numeric, $2) as result',
        [`${delta}.00`, 'Randomized valuation review'],
    );
    await rpc(
        STAFF.admin.id,
        'select public.approve_pending($1::uuid) as result',
        [request.approval_id],
    );
}

async function randomReversal() {
    const state = (await query('select pooled_cash from public.share_state where id = 1')).rows[0];
    const available = cents(state.pooled_cash);

    const shareCandidates = (await query(
        `select l.id, l.member_id, l.shares
         from public.share_ledger as l
         join public.member_holdings as h on h.member_id = l.member_id
         where l.kind = 'issue'
           and l.shares > 0
           and h.shares >= l.shares
           and not exists (
               select 1 from public.share_ledger as r
               where r.reverses_ledger_id = l.id
           )
         order by l.id limit 50`,
    )).rows;
    const cashCandidates = (await query(
        `select l.id, l.direction, l.amount
         from public.cash_ledger as l
         where not exists (
             select 1 from public.cash_ledger as r
             where r.reverses_ledger_id = l.id
         )
         order by l.id limit 50`,
    )).rows.filter((row) => row.direction === 'out' || cents(row.amount) <= available);

    const candidates = [
        ...shareCandidates.map((row) => ({ kind: 'share', id: row.id })),
        ...cashCandidates.map((row) => ({ kind: 'cash', id: row.id })),
    ];
    if (candidates.length === 0) return 'skip';
    const target = pick(candidates);

    const request = await rpc(
        STAFF.treasurer.id,
        'select public.reverse_ledger_entry($1, $2::bigint, $3) as result',
        [target.kind, target.id, 'Randomized correction'],
    );
    await rpc(
        STAFF.chair.id,
        'select public.approve_pending($1::uuid) as result',
        [request.approval_id],
    );
}

const OPERATIONS = [
    { name: 'purchase_request', weight: 28, run: randomPurchase },
    { name: 'confirm_purchase', weight: 22, run: randomConfirm },
    { name: 'reject_purchase', weight: 8, run: randomReject },
    { name: 'redeem_shares', weight: 10, run: randomRedeem },
    { name: 'cash_inflow', weight: 10, run: randomCashIn },
    { name: 'cash_outflow', weight: 8, run: randomCashOut },
    { name: 'offer_price', weight: 4, run: randomPriceChange },
    { name: 'authorized_shares', weight: 4, run: randomAuthorizedIncrease },
    { name: 'valuation_adjustment', weight: 3, run: randomValuation },
    { name: 'ledger_reversal', weight: 3, run: randomReversal },
];

function chooseOperation() {
    const total = OPERATIONS.reduce((sum, op) => sum + op.weight, 0);
    let roll = rand() * total;
    for (const operation of OPERATIONS) {
        roll -= operation.weight;
        if (roll <= 0) return operation;
    }
    return OPERATIONS.at(-1);
}

async function randomizedSuite() {
    const totalOps = Number(process.env.REGRESSION_OPS ?? 500);
    for (let index = 0; index < totalOps; index += 1) {
        const operation = chooseOperation();
        await runRandomizedOperation(operation.name, operation.run);
    }

    const summary = [...operationStats.entries()]
        .map(([name, stats]) => `${name}: ${stats.ok} ok / ${stats.skipped} skipped / ${stats.failed} failed`)
        .join('\n  ');
    console.log(`ok 2 - randomized ${totalOps} operations\n  ${summary}`);
    if (errorSamples.length > 0) {
        console.log(`  sample expected failures:\n  ${errorSamples.map((sample) =>
            `${sample.operation}: ${sample.message}`).join('\n  ')}`);
    }

    for (const name of ['purchase_request', 'confirm_purchase', 'cash_inflow']) {
        check(
            (operationStats.get(name)?.ok ?? 0) > 0,
            `randomized suite never succeeded at ${name}`,
            Object.fromEntries(operationStats),
        );
    }

    await verifyFromLedgers(`after ${totalOps} randomized operations`);
    console.log('ok 3 - independent ledger, holdings, snapshot and balance recomputation');
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

async function main() {
    console.log(`regression target: ${connection.user}@${connection.host}:${connection.port}/${connection.database}`);

    await resetDatabase();
    console.log('fixtures ready');

    await concurrencySuite();
    await randomizedSuite();

    console.log('PASS');
}

main()
    .catch((error) => {
        console.error('FAIL');
        console.error(error instanceof Error ? error.stack : error);
        process.exitCode = 1;
    })
    .finally(async () => {
        await pool.end();
    });
