class LiquidityPool {
  const LiquidityPool({
    required this.code,
    required this.name,
    required this.balance,
    required this.targetPct,
    required this.minPct,
    required this.maxPct,
    required this.actualPct,
    this.purpose,
  });

  factory LiquidityPool.fromJson(Map<String, dynamic> json) {
    return LiquidityPool(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      purpose: json['purpose'] as String?,
      balance: json['balance'] as String? ?? '0.00',
      actualPct: (json['actual_pct'] as num?)?.toDouble() ?? 0,
      targetPct: (json['target_pct'] as num?)?.toDouble() ?? 0,
      minPct: (json['min_pct'] as num?)?.toDouble() ?? 0,
      maxPct: (json['max_pct'] as num?)?.toDouble() ?? 100,
    );
  }

  final String code;
  final String name;
  final String? purpose;
  final String balance;
  final double actualPct;
  final double targetPct;
  final double minPct;
  final double maxPct;
}

class PoolOverview {
  const PoolOverview({
    required this.pooledCash,
    required this.allocated,
    required this.unallocated,
    required this.pools,
    this.policyVersion,
    this.minReservePct,
    this.reserveOk,
  });

  factory PoolOverview.fromJson(Map<String, dynamic> json) {
    final rawPools = json['pools'];
    return PoolOverview(
      pooledCash: json['pooled_cash'] as String? ?? '0.00',
      allocated: json['allocated'] as String? ?? '0.00',
      unallocated: json['unallocated'] as String? ?? '0.00',
      policyVersion: (json['policy_version'] as num?)?.toInt(),
      minReservePct: (json['min_reserve_pct'] as num?)?.toDouble(),
      reserveOk: json['reserve_ok'] as bool?,
      pools: rawPools is List
          ? rawPools
                .whereType<Map>()
                .map(
                  (item) =>
                      LiquidityPool.fromJson(item.cast<String, dynamic>()),
                )
                .toList()
          : const [],
    );
  }

  final String pooledCash;
  final String allocated;
  final String unallocated;
  final int? policyVersion;
  final double? minReservePct;
  final bool? reserveOk;
  final List<LiquidityPool> pools;
}

class PoolPolicy {
  const PoolPolicy({
    required this.version,
    required this.allocations,
    required this.minReservePct,
    required this.status,
    this.note,
    this.decisionNote,
    this.createdAt,
    this.decidedAt,
  });

  factory PoolPolicy.fromJson(Map<String, dynamic> json) {
    final raw = (json['allocations'] as Map?)?.cast<String, dynamic>() ?? {};
    return PoolPolicy(
      version: (json['version'] as num?)?.toInt() ?? 0,
      allocations: raw.map(
        (key, value) => MapEntry(key, (value as num?)?.toDouble() ?? 0),
      ),
      minReservePct: (json['min_reserve_pct'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'pending_approval',
      note: json['note'] as String?,
      decisionNote: json['decision_note'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      decidedAt: DateTime.tryParse(json['decided_at'] as String? ?? ''),
    );
  }

  final int version;
  final Map<String, double> allocations;
  final double minReservePct;
  final String status;
  final String? note;
  final String? decisionNote;
  final DateTime? createdAt;
  final DateTime? decidedAt;

  bool get isPending => status == 'pending_approval';
}

class PoolBalanceProblem {
  const PoolBalanceProblem({required this.problem, this.detail});

  factory PoolBalanceProblem.fromJson(Map<String, dynamic> json) {
    return PoolBalanceProblem(
      problem: json['problem'] as String? ?? '',
      detail: json['detail'] as String?,
    );
  }

  final String problem;
  final String? detail;
}

class DisburseCheck {
  const DisburseCheck({
    required this.ok,
    this.reason,
    this.poolBalance,
    this.reserveAfter,
    this.requiredReserve,
  });

  factory DisburseCheck.fromJson(Map<String, dynamic> json) {
    return DisburseCheck(
      ok: json['ok'] as bool? ?? false,
      reason: json['reason'] as String?,
      poolBalance: _money(json['pool_balance']),
      reserveAfter: _money(json['reserve_after']),
      requiredReserve: _money(json['required']),
    );
  }

  final bool ok;
  final String? reason;
  final String? poolBalance;
  final String? reserveAfter;
  final String? requiredReserve;

  static String? _money(Object? value) {
    if (value == null) return null;
    return value is num ? value.toStringAsFixed(2) : value.toString();
  }
}
