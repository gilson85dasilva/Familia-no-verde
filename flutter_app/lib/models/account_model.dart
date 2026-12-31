import 'transaction_model.dart';

class AccountModel {
  final String name;
  final List<TransactionModel> transactions;

  AccountModel({
    required this.name,
    this.transactions = const [],
  });

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      name: json['name'] as String,
      transactions: (json['transactions'] as List<dynamic>?)
              ?.map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'transactions': transactions.map((e) => e.toJson()).toList(),
    };
  }

  AccountModel copyWith({
    String? name,
    List<TransactionModel>? transactions,
  }) {
    return AccountModel(
      name: name ?? this.name,
      transactions: transactions ?? this.transactions,
    );
  }

  double get balance {
    return transactions.fold(0.0, (sum, tx) {
      return tx.type == 'income' ? sum + tx.amount : sum - tx.amount;
    });
  }

  double get totalIncome {
    return transactions
        .where((tx) => tx.type == 'income')
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double get totalExpense {
    return transactions
        .where((tx) => tx.type == 'expense')
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }
}
