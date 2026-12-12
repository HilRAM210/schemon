/// Teks nominal bermata uang; pemasukan diberi warna sukses.
library;

import 'package:flutter/material.dart';

import '../../models/enums.dart';
import '../../utils/formatters.dart';

class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amount,
    required this.currency,
    this.direction,
    this.style,
    this.signed = true,
    this.textAlign,
  });

  final double amount;
  final Currency currency;

  /// Bila `income`, nominal diberi tanda plus dan warna sukses.
  final Direction? direction;
  final TextStyle? style;

  /// Tampilkan tanda `+`/`-` sesuai arah dana.
  final bool signed;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = direction == Direction.income;
    final sign = signed
        ? (isIncome ? '+ ' : direction == Direction.expense ? '- ' : '')
        : '';

    final base = style ?? theme.textTheme.titleMedium;
    return Text(
      '$sign${formatAmount(amount, currency.wire)}',
      textAlign: textAlign,
      style: base?.copyWith(
        fontWeight: FontWeight.w700,
        color: isIncome ? theme.colorScheme.primary : base.color,
      ),
    );
  }
}
