import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_routes.dart';
import '../config/app_theme.dart';
import '../models/transaction_model.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

enum _TransactionFilter { all, income, expense }

class _HomePageState extends State<HomePage> {
  _TransactionFilter _filter = _TransactionFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<FinanceProvider>().loadData();
      }
    });
  }

  void _changeMonth(FinanceProvider provider, int delta) {
    final current = provider.selectedMonth;
    final next = DateTime(current.year, current.month + delta);
    provider.setMonth(next.month, next.year);
  }

  Future<void> _openTransactionForm([TransactionModel? transaction]) async {
    final result = await Navigator.pushNamed(
      context,
      AppRoutes.transactionForm,
      arguments: transaction,
    );

    if (result != null && result is String && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result)));
    }
  }

  Future<void> _openBudgetPage(FinanceProvider provider) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.budget,
      arguments: <String, int>{
        'month': provider.selectedMonthNumber,
        'year': provider.selectedYear,
      },
    );
  }

  Future<void> _confirmDeleteTransaction(
    FinanceProvider provider,
    TransactionModel transaction,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text(
          'Transaksi "${transaction.title}" akan dihapus secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final message = await provider.deleteTransaction(transaction.id);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message ?? provider.errorMessage ?? 'Gagal menghapus transaksi.',
        ),
      ),
    );
  }

  List<TransactionModel> _applyFilter(List<TransactionModel> items) {
    switch (_filter) {
      case _TransactionFilter.all:
        return items;
      case _TransactionFilter.income:
        return items
            .where((tx) => tx.type == TransactionModel.typeIncome)
            .toList();
      case _TransactionFilter.expense:
        return items
            .where((tx) => tx.type == TransactionModel.typeExpense)
            .toList();
    }
  }

  Future<void> _refreshData(
    FinanceProvider provider,
    ThemeProvider? preferences,
  ) async {
    final futures = <Future<void>>[provider.refreshFromRemote()];
    if (preferences != null) {
      futures.add(preferences.refreshRates());
    }
    await Future.wait(futures);
  }

  int _countWarningBudgets(FinanceProvider provider) {
    var count = 0;
    for (final budget in provider.budgets) {
      if (budget.limitAmount <= 0) {
        continue;
      }
      final spent = provider.spentForCategory(budget.category);
      if (spent / budget.limitAmount > 0.8) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final preferences = context.watch<ThemeProvider?>();
    final currencyCode = preferences?.displayCurrencyCode ?? 'IDR';
    final exchangeRate = preferences?.displayExchangeRate ?? 1;
    final currencyNotice =
        preferences?.rateError ??
        (preferences != null && preferences.defaultCurrency != currencyCode
            ? 'Kurs belum tersedia. Nominal sementara ditampilkan dalam IDR.'
            : null);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final periodLabel = CurrencyFormatter.formatMonthYear(
      provider.selectedMonthNumber,
      provider.selectedYear,
    );
    final filteredTransactions = _applyFilter(provider.transactions);
    final warningBudgets = _countWarningBudgets(provider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Catatkas',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton.filledTonal(
            onPressed: provider.isLoading
                ? null
                : () => _refreshData(provider, preferences),
            tooltip: 'Sinkronisasi data',
            icon: const Icon(Icons.sync_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: _HomeDrawer(
        periodLabel: periodLabel,
        onOpenBudget: () => _openBudgetPage(provider),
      ),
      body: SafeArea(
        child: provider.isLoading && provider.transactions.isEmpty
            ? const HomeSkeleton()
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => _refreshData(provider, preferences),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  itemCount: filteredTransactions.isEmpty
                      ? 2
                      : filteredTransactions.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildDashboardHeader(
                        context: context,
                        provider: provider,
                        periodLabel: periodLabel,
                        filteredCount: filteredTransactions.length,
                        warningBudgets: warningBudgets,
                        isDark: isDark,
                        currencyCode: currencyCode,
                        exchangeRate: exchangeRate,
                        currencyNotice: currencyNotice,
                      );
                    }

                    if (filteredTransactions.isEmpty) {
                      return _EmptyTransactionsCard(
                        hasAnyTransaction: provider.transactions.isNotEmpty,
                        filter: _filter,
                        onAddPressed: () => _openTransactionForm(),
                        onResetFilter: () =>
                            setState(() => _filter = _TransactionFilter.all),
                      );
                    }

                    final tx = filteredTransactions[index - 1];
                    return TransactionTile(
                      transaction: tx,
                      currencyCode: currencyCode,
                      exchangeRate: exchangeRate,
                      onTap: () => _openTransactionForm(tx),
                      onDelete: () => _confirmDeleteTransaction(provider, tx),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildDashboardHeader({
    required BuildContext context,
    required FinanceProvider provider,
    required String periodLabel,
    required int filteredCount,
    required int warningBudgets,
    required bool isDark,
    required String currencyCode,
    required double exchangeRate,
    required String? currencyNotice,
  }) {
    final theme = Theme.of(context);
    final titleColor = isDark
        ? theme.colorScheme.onSurface
        : AppColors.textPrimary;
    final subtitleColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : AppColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MonthSelectorCard(
          periodLabel: periodLabel,
          onPrevious: () => _changeMonth(provider, -1),
          onNext: () => _changeMonth(provider, 1),
        ),
        if (provider.isLoading) ...[
          const SizedBox(height: 8),
          const ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(4)),
            child: LinearProgressIndicator(minHeight: 4),
          ),
        ],
        if (provider.errorMessage != null) ...[
          const SizedBox(height: 10),
          _SyncStatusBanner(
            message: provider.errorMessage!,
            onRetry: provider.refreshFromRemote,
          ),
        ],
        if (currencyNotice != null) ...[
          const SizedBox(height: 8),
          _CurrencyFallbackNotice(message: currencyNotice),
        ],
        const SizedBox(height: 12),
        SummaryCard(
          balance: provider.balance,
          totalIncome: provider.totalIncome,
          totalExpense: provider.totalExpense,
          periodLabel: periodLabel,
          currencyCode: currencyCode,
          exchangeRate: exchangeRate,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_circle_outline_rounded,
                label: 'Catat',
                color: AppColors.primary,
                onTap: () => _openTransactionForm(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.pie_chart_outline_rounded,
                label: 'Anggaran',
                color: AppColors.secondary,
                badgeCount: warningBudgets > 0 ? warningBudgets : null,
                onTap: () => _openBudgetPage(provider),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.currency_exchange_rounded,
                label: 'Kurs',
                color: AppColors.warning,
                onTap: () => Navigator.pushNamed(context, AppRoutes.currency),
              ),
            ),
          ],
        ),
        if (warningBudgets > 0) ...[
          const SizedBox(height: 12),
          _BudgetAlertStrip(
            warningCount: warningBudgets,
            onTap: () => _openBudgetPage(provider),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Transaksi Bulan Ini',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: titleColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$filteredCount transaksi',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: subtitleColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterPill(
                label: 'Semua',
                selected: _filter == _TransactionFilter.all,
                activeColor: AppColors.primary,
                onSelected: () =>
                    setState(() => _filter = _TransactionFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Pemasukan',
                selected: _filter == _TransactionFilter.income,
                activeColor: AppColors.income,
                onSelected: () =>
                    setState(() => _filter = _TransactionFilter.income),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Pengeluaran',
                selected: _filter == _TransactionFilter.expense,
                activeColor: AppColors.expense,
                onSelected: () =>
                    setState(() => _filter = _TransactionFilter.expense),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _MonthSelectorCard extends StatelessWidget {
  const _MonthSelectorCard({
    required this.periodLabel,
    required this.onPrevious,
    required this.onNext,
  });

  final String periodLabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark
        ? theme.colorScheme.onSurface
        : AppColors.textPrimary;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            IconButton(
              onPressed: onPrevious,
              tooltip: 'Bulan sebelumnya',
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      periodLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onNext,
              tooltip: 'Bulan berikutnya',
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.badgeCount,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark
        ? theme.colorScheme.onSurface
        : AppColors.textPrimary;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  if (badgeCount != null)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warning,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$badgeCount',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetAlertStrip extends StatelessWidget {
  const _BudgetAlertStrip({required this.warningCount, required this.onTap});

  final int warningCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: AppColors.warning.withValues(alpha: isDark ? 0.18 : 0.10),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$warningCount kategori anggaran telah melebihi 80% batas bulan ini.',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.warning,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.warning,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncStatusBanner extends StatelessWidget {
  const _SyncStatusBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.warning,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.warning,
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Muat Ulang'),
          ),
        ],
      ),
    );
  }
}

class _CurrencyFallbackNotice extends StatelessWidget {
  const _CurrencyFallbackNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 12,
          color: AppColors.warning,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      selectedColor: activeColor.withValues(alpha: isDark ? 0.30 : 0.16),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected
            ? activeColor
            : (isDark
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : AppColors.textSecondary),
      ),
      side: BorderSide(
        color: selected
            ? activeColor
            : (isDark ? Colors.white24 : Colors.grey.shade300),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}

class _EmptyTransactionsCard extends StatelessWidget {
  const _EmptyTransactionsCard({
    required this.hasAnyTransaction,
    required this.filter,
    required this.onAddPressed,
    required this.onResetFilter,
  });

  final bool hasAnyTransaction;
  final _TransactionFilter filter;
  final VoidCallback onAddPressed;
  final VoidCallback onResetFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark
        ? theme.colorScheme.onSurface
        : AppColors.textPrimary;
    final subtitleColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : AppColors.textSecondary;

    final isFilteredEmpty =
        hasAnyTransaction && filter != _TransactionFilter.all;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(
                  alpha: isDark ? 0.22 : 0.10,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                size: 28,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isFilteredEmpty
                  ? 'Tidak ada transaksi pada filter ini'
                  : 'Belum ada transaksi bulan ini',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isFilteredEmpty
                  ? 'Coba tampilkan semua transaksi atau catat transaksi baru.'
                  : 'Mulai catat pemasukan dan pengeluaranmu agar keuangan tetap terkendali.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: subtitleColor),
            ),
            const SizedBox(height: 16),
            if (isFilteredEmpty)
              OutlinedButton(
                onPressed: onResetFilter,
                child: const Text('Tampilkan Semua'),
              )
            else
              FilledButton.icon(
                onPressed: onAddPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah Transaksi'),
              ),
          ],
        ),
      ),
    );
  }
}

class _HomeDrawer extends StatelessWidget {
  const _HomeDrawer({required this.periodLabel, required this.onOpenBudget});

  final String periodLabel;
  final VoidCallback onOpenBudget;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColors = isDark
        ? const [Color(0xFF16324F), Color(0xFF0F243A)]
        : const [AppColors.primary, Color(0xFF1565C0)];

    return Drawer(
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 24,
                20,
                20,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: headerColors,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Catatkas',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Keuangan Mahasiswa',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Periode: $periodLabel',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                children: [
                  _DrawerTile(
                    icon: Icons.dashboard_rounded,
                    title: 'Dashboard',
                    selected: true,
                    onTap: () => Navigator.pop(context),
                  ),
                  _DrawerTile(
                    icon: Icons.pie_chart_rounded,
                    title: 'Anggaran',
                    onTap: () {
                      Navigator.pop(context);
                      onOpenBudget();
                    },
                  ),
                  _DrawerTile(
                    icon: Icons.currency_exchange_rounded,
                    title: 'Kurs Mata Uang',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.currency);
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(),
                  ),
                  _DrawerTile(
                    icon: Icons.settings_rounded,
                    title: 'Pengaturan',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, AppRoutes.settings);
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.offline_pin_outlined,
                    size: 16,
                    color: isDark ? Colors.white54 : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mendukung cache offline SQLite',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.white54
                            : AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      leading: Icon(
        icon,
        color: selected
            ? AppColors.primary
            : (isDark
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : AppColors.textSecondary),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected
              ? AppColors.primary
              : (isDark
                    ? Theme.of(context).colorScheme.onSurface
                    : AppColors.textPrimary),
        ),
      ),
      selected: selected,
      selectedTileColor: AppColors.primary.withValues(
        alpha: isDark ? 0.20 : 0.10,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: onTap,
    );
  }
}
