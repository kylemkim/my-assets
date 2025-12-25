import 'dart:math';

/// 목표/역할:
/// - 자산(Asset) 도메인 모델(MVP)
/// - 로컬 저장을 위해 JSON 직렬화(toJson/fromJson) 제공
///
/// Input:
/// - name, kind, currency, cost, (optional) value, (optional) subKindLabel
///
/// Output:
/// - Asset 객체 + JSON(Map) 변환
enum Currency {
  jpy,
  usd,
  krw;
}

extension CurrencyX on Currency {
  String get code {
    switch (this) {
      case Currency.jpy:
        return 'JPY';
      case Currency.usd:
        return 'USD';
      case Currency.krw:
        return 'KRW';
    }
  }

  static Currency fromCode(String? code) {
    switch ((code ?? '').toUpperCase()) {
      case 'JPY':
        return Currency.jpy;
      case 'USD':
        return Currency.usd;
      case 'KRW':
        return Currency.krw;
      default:
        return Currency.jpy; // MVP 기본값
    }
  }
}

enum AssetKind {
  cash,
  stock,
  etf,
  bond,
  gold,
  crypto,
  other;
}

extension AssetKindX on AssetKind {
  String get code => name;

  static AssetKind fromCode(String? code) {
    final c = (code ?? '').toLowerCase();
    for (final k in AssetKind.values) {
      if (k.name == c) return k;
    }
    return AssetKind.other;
  }
}

/// 간단 ID 생성기 (추후 uuid 패키지로 교체 가능)
String newAssetId() {
  final now = DateTime.now().toUtc().microsecondsSinceEpoch;
  final rnd = Random().nextInt(1 << 20);
  return 'a_${now}_$rnd';
}

class Asset {
  final String id;
  final String name;

  /// 큰 분류(고정)
  final AssetKind kind;

  /// 세부분류(자유 입력) 예: "미국 주식", "일본 주식", "국내 ETF"
  final String? subKindLabel;

  /// 자산의 통화(USD/KRW/JPY)
  final Currency currency;

  /// 투입 원금(cost) - 항상 필수
  final double cost;

  /// 현재 평가금액(value) - MVP에서는 옵션(null 가능)
  final double? value;

  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  const Asset({
    required this.id,
    required this.name,
    required this.kind,
    this.subKindLabel, // ✅ 선택 입력
    required this.currency,
    required this.cost,
    required this.value,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// value가 없으면 cost로 대체(켄쨩 UX 규칙)
  double get valueOrCost => value ?? cost;

  /// (현재 - 투입) / 투입
  /// - value가 없으면 0%로 간주(= cost 대비 변화 없음)
  double get profitRate {
    if (cost == 0) return 0;
    return (valueOrCost - cost) / cost;
  }

  Asset copyWith({
    String? id,
    String? name,
    AssetKind? kind,
    String? subKindLabel,
    Currency? currency,
    double? cost,
    double? value,
    DateTime? createdAtUtc,
    DateTime? updatedAtUtc,
  }) {
    return Asset(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      subKindLabel: subKindLabel ?? this.subKindLabel,
      currency: currency ?? this.currency,
      cost: cost ?? this.cost,
      value: value ?? this.value,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'kind': kind.code,
      'subKindLabel': subKindLabel,
      'currency': currency.code,
      'cost': cost,
      'value': value,
      'createdAtUtc': createdAtUtc.toIso8601String(),
      'updatedAtUtc': updatedAtUtc.toIso8601String(),
    };
  }

  static Asset fromJson(Map<String, dynamic> json) {
    final costRaw = json['cost'];
    final valueRaw = json['value'];

    return Asset(
      id: (json['id'] as String?) ?? newAssetId(),
      name: (json['name'] as String?) ?? 'Unnamed',
      kind: AssetKindX.fromCode(json['kind'] as String?),
      subKindLabel: json['subKindLabel'] as String?,
      currency: CurrencyX.fromCode(json['currency'] as String?),
      cost: (costRaw as num).toDouble(),
      value: valueRaw == null ? null : (valueRaw as num).toDouble(),
      createdAtUtc: DateTime.tryParse(json['createdAtUtc'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      updatedAtUtc: DateTime.tryParse(json['updatedAtUtc'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}
