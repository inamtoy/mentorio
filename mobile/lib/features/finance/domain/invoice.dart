/// A bill for the student (backend finance/serializers.py). View-only in
/// the app: no in-app payment in version 1.
class Invoice {
  const Invoice({
    required this.id,
    required this.number,
    required this.groupName,
    required this.status,
    required this.total,
    required this.paid,
    required this.balance,
    required this.dueDate,
    required this.billingPeriod,
  });

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
    id: j['id'] as String,
    number: j['invoice_number'] as String? ?? '',
    groupName: j['group_name'] as String?,
    status: j['status'] as String? ?? 'pending',
    total: _amount(j['total_amount']),
    paid: _amount(j['paid_amount']),
    balance: _amount(j['balance']),
    dueDate: j['due_date'] as String? ?? '',
    billingPeriod: j['billing_period'] as String?,
  );

  final String id;
  final String number;
  final String? groupName;

  /// draft | pending | partially_paid | paid | overdue | cancelled | refunded
  final String status;

  /// In so'm. The API sends total_amount as a decimal string ("450000.00")
  /// but paid_amount and balance as numbers, so both forms are accepted.
  final num total;
  final num paid;
  final num balance;

  /// `yyyy-MM-dd`
  final String dueDate;

  /// First day of the month a monthly group fee covers; null for one-offs.
  final String? billingPeriod;

  bool get isOpen => status == 'pending' || status == 'partially_paid' || status == 'overdue';
}

num _amount(Object? v) => switch (v) {
  num n => n,
  String s => num.tryParse(s) ?? 0,
  _ => 0,
};
