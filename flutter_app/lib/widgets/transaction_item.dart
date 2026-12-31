import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../utils/app_theme.dart';
import '../utils/format_helper.dart';

class TransactionItem extends StatefulWidget {
  final TransactionModel transaction;

  /// Called when the user taps the delete button.
  final VoidCallback? onDelete;

  const TransactionItem({
    super.key,
    required this.transaction,
    this.onDelete,
  });

  @override
  State<TransactionItem> createState() => _TransactionItemState();
}

class _TransactionItemState extends State<TransactionItem> {
  bool _hovered = false;

  bool get _isIncome => widget.transaction.type == 'income';

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          // Web: background rgba(255,252,245,0.82), border rgba(25,94,99,0.08)
          color: const Color(0xFFFFFCF5).withOpacity(0.82),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered
                ? AppTheme.color2.withOpacity(0.16)
                : const Color(0xFF195E63).withOpacity(0.08),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.color2.withOpacity(_hovered ? 0.07 : 0.04),
              blurRadius: _hovered ? 36 : 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Icon chip
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                // income: rgba(142,189,182,0.35) / expense: rgba(236,225,195,0.85)
                color: _isIncome
                    ? const Color(0xFF8EBDB6).withOpacity(0.35)
                    : const Color(0xFFECE1C3).withOpacity(0.85),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _isIncome
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: 20,
                color: _isIncome ? AppTheme.primaryStrong : AppTheme.danger,
              ),
            ),
            const SizedBox(width: 12),

            // Description + category + date
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.transaction.desc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMain,
                      letterSpacing: -0.014,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        FormatHelper.getCategoryLabel(
                            widget.transaction.category),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSoft,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 3,
                        height: 3,
                        decoration: const BoxDecoration(
                          color: AppTheme.textFaint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        FormatHelper.formatDate(widget.transaction.date),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textFaint,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Amount + delete button
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${_isIncome ? '+' : '-'} ${FormatHelper.formatCurrency(widget.transaction.amount.abs())}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _isIncome ? AppTheme.primary : AppTheme.danger,
                    letterSpacing: -0.014,
                  ),
                ),
                if (widget.onDelete != null) ...[
                  const SizedBox(height: 4),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _hovered ? 1.0 : 0.0,
                    child: GestureDetector(
                      onTap: widget.onDelete,
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 16,
                        color: AppTheme.danger,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
