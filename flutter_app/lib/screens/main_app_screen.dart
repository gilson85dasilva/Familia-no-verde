import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/app_theme.dart';
import '../utils/format_helper.dart';
import '../models/app_state_model.dart';
import '../models/account_model.dart';
import '../models/transaction_model.dart';
import '../services/firebase_service.dart';
import '../widgets/glass_card.dart';

class MainAppScreen extends StatefulWidget {
  final AppStateModel initialState;
  final VoidCallback onLogout;

  const MainAppScreen({
    super.key,
    required this.initialState,
    required this.onLogout,
  });

  @override
  State<MainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen>
    with SingleTickerProviderStateMixin {
  late AppStateModel _state;
  String _activeAccountId = 'conta1';
  final _firebaseService = FirebaseService();

  // Transaction form
  final _formKey = GlobalKey<FormState>();
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedType = 'expense';
  String _selectedCategory = 'outros';
  DateTime _selectedDate = DateTime.now();
  int? _editingTransactionId;

  // Goal form
  String _goalCategory = 'alimentacao';
  final _goalAmountController = TextEditingController();

  // Filters
  final _searchController = TextEditingController();
  String _filterCategory = 'all';
  String _filterType = 'all';
  DateTime? _filterMonth;

  // Toast
  OverlayEntry? _toastEntry;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;

  // Category labels
  static const Map<String, String> _categoryLabels = {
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

  static const List<String> _expenseCategories = [
    'alimentacao',
    'moradia',
    'transporte',
    'lazer',
    'saude',
    'educacao',
    'outros',
  ];

  static const List<String> _allCategories = [
    'salario',
    'freelance',
    'investimento',
    'alimentacao',
    'moradia',
    'transporte',
    'lazer',
    'saude',
    'educacao',
    'outros',
  ];

  @override
  void initState() {
    super.initState();
    _state = widget.initialState;
    _selectedDate = DateTime.now();
    _filterMonth = DateTime(DateTime.now().year, DateTime.now().month);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();

    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _descController.dispose();
    _amountController.dispose();
    _goalAmountController.dispose();
    _searchController.dispose();
    _toastEntry?.remove();
    super.dispose();
  }

  AccountModel get _activeAccount =>
      _state.accounts[_activeAccountId] ??
      AccountModel(name: 'Principal', transactions: []);

  List<TransactionModel> get _filteredTransactions {
    final txs = _activeAccount.transactions;
    return txs.where((tx) {
      final search = _searchController.text.trim().toLowerCase();
      final matchSearch =
          search.isEmpty || tx.desc.toLowerCase().contains(search);
      final matchCat =
          _filterCategory == 'all' || tx.category == _filterCategory;
      final matchType = _filterType == 'all' || tx.type == _filterType;
      final matchMonth = _filterMonth == null ||
          (tx.date.year == _filterMonth!.year &&
              tx.date.month == _filterMonth!.month);
      return matchSearch && matchCat && matchType && matchMonth;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<TransactionModel> get _monthlyTransactions {
    final now = _filterMonth ?? DateTime.now();
    return _activeAccount.transactions
        .where((tx) => tx.date.year == now.year && tx.date.month == now.month)
        .toList();
  }

  void _showToast(String message) {
    _toastEntry?.remove();
    _toastEntry = null;

    final overlay = Overlay.of(context);
    _toastEntry = OverlayEntry(
      builder: (ctx) => Positioned(
        bottom: 40,
        left: 0,
        right: 0,
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.primaryStrong,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryStrong.withOpacity(0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: Colors.white70, size: 16),
                  const SizedBox(width: 10),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_toastEntry!);
    Future.delayed(const Duration(seconds: 3), () {
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  Future<void> _saveState() async {
    await _firebaseService.saveToCloud(_state);
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _descController.clear();
    _amountController.clear();
    setState(() {
      _selectedType = 'expense';
      _selectedCategory = 'outros';
      _selectedDate = DateTime.now();
      _editingTransactionId = null;
    });
  }

  Future<void> _submitTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    final desc = _descController.text.trim();
    final amount = double.tryParse(
            _amountController.text.trim().replaceAll(',', '.')) ??
        0;

    if (amount <= 0) {
      _showToast('Digite um valor maior que zero.');
      return;
    }

    final tx = TransactionModel(
      id: _editingTransactionId ?? DateTime.now().millisecondsSinceEpoch,
      desc: desc,
      amount: amount,
      type: _selectedType,
      category: _selectedCategory,
      date: _selectedDate,
    );

    final account = _activeAccount;
    List<TransactionModel> updatedTxs;

    if (_editingTransactionId != null) {
      updatedTxs = account.transactions
          .map((t) => t.id == _editingTransactionId ? tx : t)
          .toList();
    } else {
      updatedTxs = [...account.transactions, tx];
    }

    final updatedAccount = account.copyWith(transactions: updatedTxs);
    final updatedAccounts =
        Map<String, AccountModel>.from(_state.accounts);
    updatedAccounts[_activeAccountId] = updatedAccount;

    setState(() {
      _state = _state.copyWith(accounts: updatedAccounts);
    });

    await _saveState();
    _resetForm();
    _showToast(_editingTransactionId != null
        ? 'Registro atualizado com sucesso.'
        : 'Registro criado com sucesso.');
  }

  void _editTransaction(TransactionModel tx) {
    _descController.text = tx.desc;
    _amountController.text = tx.amount.toStringAsFixed(2);
    setState(() {
      _selectedType = tx.type;
      _selectedCategory = tx.category;
      _selectedDate = tx.date;
      _editingTransactionId = tx.id;
    });
  }

  Future<void> _deleteTransaction(int id) async {
    final account = _activeAccount;
    final updatedTxs =
        account.transactions.where((t) => t.id != id).toList();
    final updatedAccount = account.copyWith(transactions: updatedTxs);
    final updatedAccounts =
        Map<String, AccountModel>.from(_state.accounts);
    updatedAccounts[_activeAccountId] = updatedAccount;

    setState(() {
      _state = _state.copyWith(accounts: updatedAccounts);
      if (_editingTransactionId == id) _resetForm();
    });

    await _saveState();
  }

  Future<void> _clearAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.color1,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Limpar conta',
          style: TextStyle(
              color: AppTheme.textMain, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Deseja apagar o histórico desta conta?',
          style: TextStyle(color: AppTheme.textSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(color: AppTheme.textSoft)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Limpar',
                style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final updatedAccounts =
        Map<String, AccountModel>.from(_state.accounts);
    updatedAccounts[_activeAccountId] =
        _activeAccount.copyWith(transactions: []);
    setState(() {
      _state = _state.copyWith(accounts: updatedAccounts);
    });
    await _saveState();
  }

  Future<void> _saveGoal() async {
    final amount =
        double.tryParse(_goalAmountController.text.replaceAll(',', '.')) ?? 0;
    if (amount < 0) {
      _showToast('Digite um valor de meta válido.');
      return;
    }
    final updatedGoals = Map<String, double>.from(_state.goals);
    updatedGoals[_goalCategory] = amount;

    setState(() {
      _state = _state.copyWith(goals: updatedGoals);
    });
    await _saveState();
    _goalAmountController.clear();
    _showToast('Meta salva com sucesso.');
  }

  Future<void> _handleLogout() async {
    await _firebaseService.signOut();
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.color1,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF7F3E8),
              Color(0xFFEFE5CD),
              Color(0xFFEAD9B2),
            ],
          ),
        ),
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            children: [
              _buildNavBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1000),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDashboardHeader(),
                          const SizedBox(height: 24),
                          _buildAccountTabs(),
                          const SizedBox(height: 24),
                          _buildMainGrid(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Nav Bar ─────────────────────────────────────────────────────────────────
  Widget _buildNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xC2FCFEF5),
        border: Border(
          bottom: BorderSide(
            color: AppTheme.color2.withOpacity(0.10),
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF84BEB4), AppTheme.primary],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: const TextSpan(
                      children: [
                        TextSpan(
                          text: 'Finanças',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textMain,
                            letterSpacing: -0.3,
                          ),
                        ),
                        TextSpan(
                          text: 'Pro',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'PAINEL FINANCEIRO PESSOAL',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                      color: AppTheme.textSoft,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppTheme.color2.withOpacity(0.08)),
                ),
                child: Text(
                  _firebaseService.currentUser != null
                      ? 'Salvo na nuvem'
                      : 'Modo local',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                    color: AppTheme.textSoft,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withOpacity(0.9),
                      const Color(0xFFFBF6E8).withOpacity(0.9),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppTheme.color2.withOpacity(0.08)),
                ),
                child: Text(
                  _state.userName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMain,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.logout_rounded, size: 18),
                color: AppTheme.textSoft,
                tooltip: 'Sair',
                onPressed: _handleLogout,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Dashboard Header ─────────────────────────────────────────────────────────
  Widget _buildDashboardHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xB8FFFCF5),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: AppTheme.color2.withOpacity(0.12)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.dashboard_rounded,
                  color: AppTheme.primaryStrong, size: 14),
              SizedBox(width: 6),
              Text(
                'DASHBOARD',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                  color: AppTheme.primaryStrong,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Sua visão financeira do dia a dia',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: AppTheme.textMain,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Cadastre movimentações rapidamente e acompanhe o impacto no saldo de cada conta.',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.textSoft,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ── Account Tabs ─────────────────────────────────────────────────────────────
  Widget _buildAccountTabs() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF2FFFEFA), Color(0xD9FBF6E8)],
        ),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: AppTheme.color2.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.color2.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTab('conta1', 'Principal'),
          const SizedBox(width: 4),
          _buildTab('conta2', 'Reserva'),
        ],
      ),
    );
  }

  Widget _buildTab(String id, String label) {
    final isActive = _activeAccountId == id;
    return GestureDetector(
      onTap: () => setState(() => _activeAccountId = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryStrong : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppTheme.primaryStrong.withOpacity(0.24),
                    blurRadius: 26,
                    offset: const Offset(0, 14),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isActive ? Colors.white : AppTheme.textSoft,
          ),
        ),
      ),
    );
  }

  // ── Main Grid ────────────────────────────────────────────────────────────────
  Widget _buildMainGrid() {
    final isWide = MediaQuery.of(context).size.width >= 768;

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 340, child: _buildLeftColumn()),
          const SizedBox(width: 24),
          Expanded(child: _buildRightColumn()),
        ],
      );
    }

    return Column(
      children: [
        _buildLeftColumn(),
        const SizedBox(height: 24),
        _buildRightColumn(),
      ],
    );
  }

  // ── Left Column ──────────────────────────────────────────────────────────────
  Widget _buildLeftColumn() {
    final account = _activeAccount;
    return Column(
      children: [
        _buildHeroPanel(account),
        const SizedBox(height: 16),
        _buildIncomeExpenseCards(account),
        const SizedBox(height: 16),
        _buildTransactionForm(),
      ],
    );
  }

  Widget _buildHeroPanel(AccountModel account) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFA195E63), Color(0xEF3E838C)],
        ),
        borderRadius: BorderRadius.circular(32),
        border:
            Border.all(color: Colors.white.withOpacity(0.16)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.color2.withOpacity(0.18),
            blurRadius: 70,
            offset: const Offset(0, 24),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Conta ${account.name}'.toUpperCase(),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                  color: Colors.white.withOpacity(0.65),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                FormatHelper.formatCurrency(account.balance),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Um painel simples para acompanhar entradas, saídas e manter tudo mais organizado.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.78),
                  height: 1.5,
                ),
              ),
            ],
          ),
          Positioned(
            right: -8,
            bottom: -8,
            child: Icon(
              Icons.account_balance_rounded,
              size: 80,
              color: Colors.white.withOpacity(0.10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeExpenseCards(AccountModel account) {
    return Row(
      children: [
        Expanded(
          child: _buildMiniCard(
            label: 'Entradas',
            value: FormatHelper.formatCurrency(account.totalIncome),
            valueColor: AppTheme.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMiniCard(
            label: 'Saídas',
            value: FormatHelper.formatCurrency(account.totalExpense),
            valueColor: AppTheme.danger,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniCard(
      {required String label,
      required String value,
      required Color valueColor}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF2FFFEFA), Color(0xD9FBF6E8)],
        ),
        borderRadius: BorderRadius.circular(26),
        border:
            Border.all(color: AppTheme.color2.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.color2.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.5,
              color: AppTheme.textSoft,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: valueColor,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionForm() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.add_rounded,
                  color: AppTheme.textMain, size: 18),
              const SizedBox(width: 8),
              Text(
                _editingTransactionId != null
                    ? 'Editar registro'
                    : 'Novo registro',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMain,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              children: [
                _formField(
                  controller: _descController,
                  hint: 'Descrição',
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe a descrição'
                      : null,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _formField(
                        controller: _amountController,
                        hint: 'Valor',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty)
                            return 'Informe o valor';
                          if ((double.tryParse(
                                      v.replaceAll(',', '.')) ??
                                  0) <=
                              0) return 'Valor inválido';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildDropdown<String>(
                        value: _selectedType,
                        items: const {
                          'income': 'Receita',
                          'expense': 'Despesa',
                        },
                        onChanged: (v) =>
                            setState(() => _selectedType = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildDropdown<String>(
                  value: _selectedCategory,
                  items: {
                    for (var c in _allCategories)
                      c: _categoryLabels[c] ?? c
                  },
                  onChanged: (v) =>
                      setState(() => _selectedCategory = v!),
                ),
                const SizedBox(height: 10),
                _buildDatePicker(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _submitTransaction,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppTheme.primary,
                                AppTheme.primaryStrong
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryStrong
                                    .withOpacity(0.22),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _editingTransactionId != null
                                ? 'Salvar alterações'
                                : 'Registrar',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_editingTransactionId != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: _resetForm,
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.45),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppTheme.color2
                                      .withOpacity(0.12)),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Cancelar edição',
                              style: TextStyle(
                                color: AppTheme.textMain,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _formField({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(
          fontSize: 13,
          color: AppTheme.textMain,
          fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: AppTheme.textFaint, fontSize: 13),
        filled: true,
        fillColor: const Color(0xF5FFFCF6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: AppTheme.color2.withOpacity(0.11)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              BorderSide(color: AppTheme.color2.withOpacity(0.11)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppTheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
              color: AppTheme.danger.withOpacity(0.5)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppTheme.danger, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
        isDense: true,
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required Map<T, String> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xF5FFFCF6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.color2.withOpacity(0.11)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          style: const TextStyle(
              fontSize: 13,
              color: AppTheme.textMain,
              fontWeight: FontWeight.w500),
          items: items.entries
              .map((e) => DropdownMenuItem<T>(
                    value: e.key,
                    child: Text(e.value),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.light(
                primary: AppTheme.primary,
                onPrimary: Colors.white,
                surface: Color(0xFFF5F2E7),
                onSurface: AppTheme.textMain,
              ),
            ),
            child: child!,
          ),
        );
        if (picked != null) setState(() => _selectedDate = picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xF5FFFCF6),
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: AppTheme.color2.withOpacity(0.11)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded,
                size: 16, color: AppTheme.textFaint),
            const SizedBox(width: 8),
            Text(
              FormatHelper.formatDate(_selectedDate),
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textMain,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Right Column ─────────────────────────────────────────────────────────────
  Widget _buildRightColumn() {
    return Column(
      children: [
        _buildChartsRow(),
        const SizedBox(height: 20),
        _buildHistoryCard(),
      ],
    );
  }

  Widget _buildChartsRow() {
    final isWide = MediaQuery.of(context).size.width >= 1024;
    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _buildMonthlySummaryCard()),
          const SizedBox(width: 20),
          Expanded(child: _buildGoalsCard()),
        ],
      );
    }
    return Column(
      children: [
        _buildMonthlySummaryCard(),
        const SizedBox(height: 20),
        _buildGoalsCard(),
      ],
    );
  }

  Widget _buildMonthlySummaryCard() {
    final monthly = _monthlyTransactions;
    double income = 0;
    double expense = 0;
    for (final tx in monthly) {
      if (tx.type == 'income') {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }
    final net = income - expense;
    final total = income + expense;
        ? FormatHelper.formatMonthYear(_filterMonth!)
        : FormatHelper.formatMonthYear(DateTime.now());

    // Top expense categories
    final Map<String, double> catTotals = {};
    for (final tx
        in monthly.where((t) => t.type == 'expense')) {
      catTotals[tx.category] =
          (catTotals[tx.category] ?? 0) + tx.amount;
    }
    final topCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5 = topCats.take(5).toList();
    final maxCat =
        top5.isNotEmpty ? top5.first.value : 1.0;

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resumo mensal',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textMain,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Entradas e saídas do mês selecionado.',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.textSoft),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xB8FFFCF5),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: AppTheme.color2.withOpacity(0.12)),
                ),
                child: Text(
                  monthLabel,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: AppTheme.primaryStrong,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Donut + mini cards
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildDonutChart(income, expense, net, total),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildMiniMetric(
                            label: 'Receitas',
                            value: FormatHelper.formatCurrency(income),
                            valueColor: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMiniMetric(
                            label: 'Despesas',
                            value: FormatHelper.formatCurrency(expense),
                            valueColor: AppTheme.danger,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildBarChart(income, expense),
                  ],
                ),
              ),
            ],
          ),
          if (top5.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.56),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AppTheme.color2.withOpacity(0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Categorias do mês',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textMain,
                        ),
                      ),
                      Text(
                        'Top despesas',
                        style: TextStyle(
                            fontSize: 10, color: AppTheme.textSoft),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...top5.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildCategoryBar(
                          label: _categoryLabels[e.key] ?? e.key,
                          amount: e.value,
                          maxAmount: maxCat,
                        ),
                      )),
                ],
              ),
            ),
          ],
          if (top5.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Sem despesas no mês para gerar gráfico por categoria.',
                style: TextStyle(
                    fontSize: 12, color: AppTheme.textSoft),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDonutChart(
      double income, double expense, double net, double total) {
    final incomeAngle = total > 0 ? income / total : 0.5;
    return SizedBox(
      width: 110,
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 0,
              centerSpaceRadius: 38,
              sections: [
                PieChartSectionData(
                  value: income > 0 ? income : 0.001,
                  color: AppTheme.primary,
                  radius: 16,
                  showTitle: false,
                ),
                PieChartSectionData(
                  value: expense > 0 ? expense : 0.001,
                  color: AppTheme.danger,
                  radius: 16,
                  showTitle: false,
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SALDO',
                style: TextStyle(
                  fontSize: 7,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                  color: AppTheme.textFaint,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                FormatHelper.formatCurrency(net),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textMain,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetric(
      {required String label,
      required String value,
      required Color valueColor}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF2FFFEFA), Color(0xD9FBF6E8)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppTheme.color2.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
              color: AppTheme.textSoft,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(double income, double expense) {
    final maxVal = [income, expense, 1.0].reduce((a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.56),
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: AppTheme.color2.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _legendDot(AppTheme.primary),
              const SizedBox(width: 4),
              Text('Receitas',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSoft)),
              const SizedBox(width: 12),
              _legendDot(AppTheme.danger),
              const SizedBox(width: 4),
              Text('Despesas',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSoft)),
            ],
          ),
          const SizedBox(height: 10),
          _barRow(income, maxVal, AppTheme.primary),
          const SizedBox(height: 8),
          _barRow(expense, maxVal, AppTheme.danger),
        ],
      ),
    );
  }

  Widget _legendDot(Color color) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _barRow(double value, double maxVal, Color color) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final fraction = maxVal > 0 ? value / maxVal : 0.0;
        return Stack(
          children: [
            Container(
              height: 12,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.color2.withOpacity(0.08),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              height: 12,
              width: constraints.maxWidth * fraction,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withOpacity(0.7), color],
                ),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.2),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryBar({
    required String label,
    required double amount,
    required double maxAmount,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMain)),
            Text(FormatHelper.formatCurrency(amount),
                style: TextStyle(
                    fontSize: 11, color: AppTheme.textSoft)),
          ],
        ),
        const SizedBox(height: 4),
        LayoutBuilder(builder: (ctx, constraints) {
          final fraction = maxAmount > 0 ? amount / maxAmount : 0.0;
          return Stack(
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: AppTheme.color2.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8FC9BF), AppTheme.primary],
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildGoalsCard() {
    final monthly = _monthlyTransactions;
    final goals = _state.goals.entries
        .where((e) => (e.value) > 0)
        .toList();

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Metas por categoria',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textMain,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Defina limites mensais para suas despesas.',
            style:
                TextStyle(fontSize: 12, color: AppTheme.textSoft),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDropdown<String>(
                  value: _goalCategory,
                  items: {
                    for (var c in _expenseCategories)
                      c: _categoryLabels[c] ?? c
                  },
                  onChanged: (v) =>
                      setState(() => _goalCategory = v!),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _goalAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  style: const TextStyle(
                      fontSize: 13, color: AppTheme.textMain),
                  decoration: InputDecoration(
                    hintText: 'Meta mensal',
                    hintStyle: TextStyle(
                        color: AppTheme.textFaint, fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xF5FFFCF6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: AppTheme.color2.withOpacity(0.11)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: AppTheme.color2.withOpacity(0.11)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                          color: AppTheme.primary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _saveGoal,
                child: Container(
                  height: 44,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.primaryStrong],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryStrong
                            .withOpacity(0.2),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Salvar',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (goals.isEmpty)
            Text(
              'Defina metas mensais para acompanhar seus limites por categoria.',
              style: TextStyle(
                  fontSize: 12, color: AppTheme.textSoft),
            )
          else
            ...goals.map((e) {
              final spent = monthly
                  .where((tx) =>
                      tx.type == 'expense' &&
                      tx.category == e.key)
                  .fold(0.0, (sum, tx) => sum + tx.amount);
              final goal = e.value;
              final remaining = goal - spent;
              final exceeded = remaining < 0;
              final fraction =
                  goal > 0 ? (spent / goal).clamp(0.0, 1.0) : 0.0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xF2FFFEFA), Color(0xD9FBF6E8)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: AppTheme.color2.withOpacity(0.12)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _categoryLabels[e.key] ?? e.key,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textMain,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            'Meta ${FormatHelper.formatCurrency(goal)}',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSoft),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        exceeded
                            ? 'Excedido em ${FormatHelper.formatCurrency(remaining.abs())}'
                            : 'Restante ${FormatHelper.formatCurrency(remaining)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: exceeded
                              ? AppTheme.danger
                              : AppTheme.textSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Stack(
                        children: [
                          Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppTheme.color2.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: fraction,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: exceeded
                                      ? [
                                          const Color(0xFFECE1C3),
                                          AppTheme.danger
                                        ]
                                      : [
                                          const Color(0xFF8EBDB6),
                                          AppTheme.primary
                                        ],
                                ),
                                borderRadius:
                                    BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Gasto no mês: ${FormatHelper.formatCurrency(spent)}',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSoft),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildHistoryCard() {
    final filtered = _filteredTransactions;
    final all = _activeAccount.transactions;

    double inc = 0, exp = 0;
    for (final tx in filtered) {
      if (tx.type == 'income') {
        inc += tx.amount;
      } else {
        exp += tx.amount;
      }
    }
    final summarySuffix = filtered.isEmpty
        ? 'Nenhum lançamento encontrado para os filtros atuais.'
        : '${filtered.length} lançamento(s) • Entradas ${FormatHelper.formatCurrency(inc)} • Saídas ${FormatHelper.formatCurrency(exp)} • Saldo ${FormatHelper.formatCurrency(inc - exp)}';

    return GlassCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Histórico',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textMain,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Text(
                      summarySuffix,
                      style: TextStyle(
                          fontSize: 11, color: AppTheme.textSoft),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: _clearAccount,
                child: Text(
                  'Limpar conta',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: AppTheme.danger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Filter row
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 180,
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textMain),
                  decoration: InputDecoration(
                    hintText: 'Buscar por descrição',
                    hintStyle: TextStyle(
                        color: AppTheme.textFaint, fontSize: 12),
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 16, color: AppTheme.textFaint),
                    filled: true,
                    fillColor: const Color(0xF5FFFCF6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: AppTheme.color2.withOpacity(0.11)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: AppTheme.color2.withOpacity(0.11)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                          color: AppTheme.primary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 160,
                child: _buildDropdown<String>(
                  value: _filterCategory,
                  items: {
                    'all': 'Todas as categorias',
                    ..._allCategories.asMap().map((_, c) =>
                        MapEntry(c, _categoryLabels[c] ?? c)),
                  },
                  onChanged: (v) =>
                      setState(() => _filterCategory = v!),
                ),
              ),
              SizedBox(
                width: 160,
                child: _buildDropdown<String>(
                  value: _filterType,
                  items: const {
                    'all': 'Todos os tipos',
                    'income': 'Somente receitas',
                    'expense': 'Somente despesas',
                  },
                  onChanged: (v) =>
                      setState(() => _filterType = v!),
                ),
              ),
              GestureDetector(
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _filterMonth ?? now,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                    builder: (ctx, child) => Theme(
                      data: Theme.of(ctx).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: AppTheme.primary,
                          onPrimary: Colors.white,
                          surface: Color(0xFFF5F2E7),
                          onSurface: AppTheme.textMain,
                        ),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) {
                    setState(() => _filterMonth =
                        DateTime(picked.year, picked.month));
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xF5FFFCF6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AppTheme.color2.withOpacity(0.11)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.calendar_month_rounded,
                          size: 14, color: AppTheme.textFaint),
                      const SizedBox(width: 6),
                      Text(
                        _filterMonth != null
                            ? '${_filterMonth!.month.toString().padLeft(2, '0')}/${_filterMonth!.year}'
                            : 'Mês',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMain,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() {
                  _searchController.clear();
                  _filterCategory = 'all';
                  _filterType = 'all';
                  _filterMonth = DateTime(
                      DateTime.now().year, DateTime.now().month);
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AppTheme.color2.withOpacity(0.12)),
                  ),
                  child: const Text(
                    'Limpar filtros',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMain,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            _buildEmptyState(all.isEmpty)
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: 10),
              itemBuilder: (ctx, i) =>
                  _buildTransactionItem(filtered[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(TransactionModel tx) {
    final isIncome = tx.type == 'income';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xD2FFFCF5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.color2.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.color2.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isIncome
                  ? const Color(0x598EBDB6)
                  : const Color(0xD9ECE1C3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isIncome
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 16,
              color: isIncome
                  ? AppTheme.primaryStrong
                  : AppTheme.danger,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.desc,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textMain,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${FormatHelper.formatDate(tx.date)} • ${_categoryLabels[tx.category] ?? tx.category}',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: AppTheme.textSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            FormatHelper.formatCurrency(tx.amount),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isIncome ? AppTheme.primary : AppTheme.danger,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 16),
            color: AppTheme.textSoft,
            onPressed: () => _editTransaction(tx),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 16),
            color: AppTheme.textSoft,
            onPressed: () => _deleteTransaction(tx.id),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool noTransactions) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF84BEB4), AppTheme.primary],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.receipt_long_rounded,
                  color: Colors.white, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              noTransactions
                  ? 'Nenhum registro ainda.'
                  : 'Nenhum resultado para os filtros.',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMain,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              noTransactions
                  ? 'Adicione sua primeira movimentação para começar a acompanhar o saldo.'
                  : 'Tente limpar os filtros ou escolher outro período/categoria.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12, color: AppTheme.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}
