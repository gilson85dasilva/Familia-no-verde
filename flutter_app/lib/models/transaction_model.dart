class TransactionModel {
  final int id;
  final String desc;
  final double amount;
  final String type;
  final String category;
  final DateTime date;

  TransactionModel({
    required this.id,
    required this.desc,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as int,
      desc: json['desc'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      category: json['category'] as String,
      date: DateTime.parse(json['date'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'desc': desc,
      'amount': amount,
      'type': type,
      'category': category,
      'date': date.toIso8601String().split('T')[0],
    };
  }

  TransactionModel copyWith({
    int? id,
    String? desc,
    double? amount,
    String? type,
    String? category,
    DateTime? date,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      desc: desc ?? this.desc,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      date: date ?? this.date,
    );
  }
}
