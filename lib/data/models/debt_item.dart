class DebtItem {
  DebtItem({
    required this.id,
    required this.platform,
    required this.debtorName,
    required this.amount,
    required this.loanDate,
    required this.tenorMonths,
    required this.installmentNumber,
    required this.monthlyCost,
    required this.dueDate,
    required this.createdAt,
    this.note,
    this.isPaid = false,
  });

  final String id;
  final String platform;
  final String debtorName;
  final double amount;
  final DateTime loanDate;
  final int tenorMonths;
  final int installmentNumber;
  final double monthlyCost;
  final DateTime dueDate;
  final DateTime createdAt;
  final String? note;
  final bool isPaid;

  DebtItem copyWith({
    String? id,
    String? platform,
    String? debtorName,
    double? amount,
    DateTime? loanDate,
    int? tenorMonths,
    int? installmentNumber,
    double? monthlyCost,
    DateTime? dueDate,
    DateTime? createdAt,
    String? note,
    bool? isPaid,
  }) {
    return DebtItem(
      id: id ?? this.id,
      platform: platform ?? this.platform,
      debtorName: debtorName ?? this.debtorName,
      amount: amount ?? this.amount,
      loanDate: loanDate ?? this.loanDate,
      tenorMonths: tenorMonths ?? this.tenorMonths,
      installmentNumber: installmentNumber ?? this.installmentNumber,
      monthlyCost: monthlyCost ?? this.monthlyCost,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
      isPaid: isPaid ?? this.isPaid,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'platform': platform,
      'debtorName': debtorName,
      'amount': amount,
      'loanDate': loanDate.toIso8601String(),
      'tenorMonths': tenorMonths,
      'installmentNumber': installmentNumber,
      'monthlyCost': monthlyCost,
      'dueDate': dueDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'note': note,
      'isPaid': isPaid,
    };
  }

  factory DebtItem.fromJson(Map<String, dynamic> json) {
    return DebtItem(
      id: json['id'] as String,
      platform: (json['platform'] as String?) ?? 'Lainnya',
      debtorName: json['debtorName'] as String,
      amount: (json['amount'] as num).toDouble(),
      loanDate: json['loanDate'] == null
          ? DateTime.parse(json['dueDate'] as String)
          : DateTime.parse(json['loanDate'] as String),
      tenorMonths: json['tenorMonths'] as int? ?? 1,
      installmentNumber: json['installmentNumber'] as int? ?? 1,
      monthlyCost:
          (json['monthlyCost'] as num?)?.toDouble() ??
          (json['amount'] as num).toDouble(),
      dueDate: DateTime.parse(json['dueDate'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      note: json['note'] as String?,
      isPaid: json['isPaid'] as bool? ?? false,
    );
  }
}
