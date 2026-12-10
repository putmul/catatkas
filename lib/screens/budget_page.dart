import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/finance_provider.dart';
import '../widgets/budget_progress_card.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  static const _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  bool _argumentsApplied = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argumentsApplied) {
      return;
    }
    _argumentsApplied = true;
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is Map) {
      final month = arguments['month'];
      final year = arguments['year'];
      if (month is int && year is int) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          final provider = context.read<FinanceProvider>();
          if (provider.selectedMonthNumber != month ||
              provider.selectedYear != year) {
            provider.setMonth(month, year);
          }
        });
      }
    }
  }

  void _changeMonth(FinanceProvider provider, int delta) {
    final current = provider.selectedMonth;
    final next = DateTime(current.year, current.month + delta);
    provider.setMonth(next.month, next.year);
  }

  Future<void> _editBudget(FinanceProvider provider, String category) async {
    final budget = provider.budgetForCategory(category);
    final controller = TextEditingController(
      text: budget == null ? '' : budget.limitAmount.toStringAsFixed(0),
    );

    final limit = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Anggaran $category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Batas anggaran',
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(controller.text);
              if (value == null || value <= 0) {
                return;
              }
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (limit == null) {
      return;
    }

    final message = await provider.saveBudget(
      category: category,
      limit: limit,
      month: provider.selectedMonthNumber,
      year: provider.selectedYear,
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message ??
              provider.errorMessage ??
              'Gagal menyimpan anggaran.',
        ),
      ),
    );
  }

  Future<void> _deleteBudget(FinanceProvider provider, String category) async {
    final budget = provider.budgetForCategory(category);
    if (budget == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus anggaran?'),
        content: Text('Batas anggaran $category akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    final message = await provider.deleteBudget(budget.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message ?? provider.errorMessage ?? 'Gagal menghapus anggaran.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final month = provider.selectedMonth;

    return Scaffold(
      appBar: AppBar(title: const Text('Anggaran')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _changeMonth(provider, -1),
                    tooltip: 'Bulan sebelumnya',
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${_monthNames[month.month - 1]} ${month.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _changeMonth(provider, 1),
                    tooltip: 'Bulan berikutnya',
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            if (provider.isLoading) const LinearProgressIndicator(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: TransactionModel.categories.length,
                itemBuilder: (context, index) {
                  final category = TransactionModel.categories[index];
                  final budget = provider.budgetForCategory(category);
                  return BudgetProgressCard(
                    category: category,
                    spent: provider.spentForCategory(category),
                    limitAmount: budget?.limitAmount ?? 0,
                    onTap: () => _editBudget(provider, category),
                    onDelete: budget == null
                        ? null
                        : () => _deleteBudget(provider, category),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
