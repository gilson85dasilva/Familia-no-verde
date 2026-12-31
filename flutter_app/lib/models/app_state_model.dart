import 'account_model.dart';

class AppStateModel {
  final String userName;
  final String userEmail;
  final Map<String, double> goals;
  final Map<String, AccountModel> accounts;

  AppStateModel({
    required this.userName,
    required this.userEmail,
    required this.goals,
    required this.accounts,
  });

  factory AppStateModel.empty() {
    return AppStateModel(
      userName: 'Usuário',
      userEmail: '',
      goals: {
        'alimentacao': 0,
        'moradia': 0,
        'transporte': 0,
        'lazer': 0,
        'saude': 0,
        'educacao': 0,
        'outros': 0,
      },
      accounts: {
        'conta1': AccountModel(name: 'Principal', transactions: []),
        'conta2': AccountModel(name: 'Reserva', transactions: []),
      },
    );
  }

  factory AppStateModel.fromJson(Map<String, dynamic> json) {
    return AppStateModel(
      userName: json['userName'] as String? ?? 'Usuário',
      userEmail: json['userEmail'] as String? ?? '',
      goals: Map<String, double>.from(
        (json['goals'] as Map<String, dynamic>?)?.map(
              (key, value) => MapEntry(key, (value as num).toDouble()),
            ) ??
            {},
      ),
      accounts: (json['accounts'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(
              key,
              AccountModel.fromJson(value as Map<String, dynamic>),
            ),
          ) ??
          {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userName': userName,
      'userEmail': userEmail,
      'goals': goals,
      'accounts': accounts.map((key, value) => MapEntry(key, value.toJson())),
    };
  }

  AppStateModel copyWith({
    String? userName,
    String? userEmail,
    Map<String, double>? goals,
    Map<String, AccountModel>? accounts,
  }) {
    return AppStateModel(
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      goals: goals ?? this.goals,
      accounts: accounts ?? this.accounts,
    );
  }
}
