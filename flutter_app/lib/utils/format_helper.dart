import 'package:intl/intl.dart';

class FormatHelper {
  static String formatCurrency(double value) {
    final formatter = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: 'R\$',
      decimalDigits: 2,
    );
    return formatter.format(value);
  }

  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy', 'pt_BR').format(date);
  }

  static String getCategoryLabel(String category) {
    const labels = {
      'salario': 'Salário',
      'freelance': 'Freelance',
      'investimento': 'Investimento',
      'alimentacao': 'Alimentação',
      'moradia': 'Moradia',
      'transporte': 'Transporte',
      'lazer': 'Lazer',
      'saude': 'Saúde',
      'educacao': 'Educação',
      'outros': 'Outros',
    };
    return labels[category] ?? 'Outros';
  }

  static String getFirebaseErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Esse email já está em uso.';
      case 'invalid-email':
        return 'O email informado é inválido.';
      case 'weak-password':
        return 'A senha é fraca. Use pelo menos 6 caracteres.';
      case 'invalid-credential':
        return 'Email ou senha inválidos.';
      case 'user-not-found':
        return 'Conta não encontrada para esse email.';
      case 'wrong-password':
        return 'Senha incorreta.';
      case 'network-request-failed':
        return 'Falha de rede. Verifique sua conexão.';
      default:
        return 'Ocorreu um erro inesperado.';
    }
  }
}
