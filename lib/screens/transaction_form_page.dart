import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/transaction_model.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/transaction_tile.dart';

class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({super.key});

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _categoryFieldKey = GlobalKey<FormFieldState<String>>();
  final _categoryAnchorKey = GlobalKey();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  TransactionModel? _editing;
  bool _initialized = false;
  bool _isSaving = false;
  bool _amountTouched = false;
  bool _pendingAmountRefresh = false;
  String _amountDisplayCurrency = 'IDR';
  String _type = TransactionModel.typeExpense;
  String? _category;
  DateTime _date = DateTime.now();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    _initialized = true;
    final preferences = context.read<ThemeProvider?>();
    _amountDisplayCurrency = preferences?.displayCurrencyCode ?? 'IDR';
    final exchangeRate = preferences?.displayExchangeRate ?? 1;
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is TransactionModel) {
      _editing = arguments;
      _titleController.text = arguments.title;
      _amountController.text = (arguments.amount * exchangeRate)
          .toStringAsFixed(_decimalDigits(_amountDisplayCurrency));
      _noteController.text = arguments.note ?? '';
      _type = arguments.type;
      _category = arguments.category;
      _date = arguments.date;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _isEditing => _editing != null;

  String get _dateLabel {
    final day = _date.day.toString().padLeft(2, '0');
    final month = _date.month.toString().padLeft(2, '0');
    return '$day/$month/${_date.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final provider = context.read<FinanceProvider>();
    final preferences = context.read<ThemeProvider?>();
    final exchangeRate = preferences?.displayExchangeRate ?? 1;
    final note = _noteController.text.trim();
    setState(() => _isSaving = true);

    String? message;
    if (_isEditing) {
      message = await provider.updateTransaction(
        TransactionModel(
          id: _editing!.id,
          title: _titleController.text.trim(),
          amount: _parseAmount(_amountController.text) / exchangeRate,
          type: _type,
          category: _type == TransactionModel.typeIncome ? '' : _category!,
          date: _date,
          note: note.isEmpty ? null : note,
        ),
      );
    } else {
      message = await provider.addTransaction(
        title: _titleController.text.trim(),
        amount: _parseAmount(_amountController.text) / exchangeRate,
        type: _type,
        category: _type == TransactionModel.typeIncome ? '' : _category!,
        date: _date,
        note: note.isEmpty ? null : note,
      );
    }

    if (!mounted) {
      return;
    }
    setState(() => _isSaving = false);

    if (message != null) {
      Navigator.pop(context, message);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(provider.errorMessage ?? 'Gagal menyimpan transaksi.'),
      ),
    );
  }

  Widget _categoryOption(BuildContext context, String category) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            TransactionTile.categoryIcon(category),
            size: 18,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            category,
            style: AppType.body.copyWith(
              color: AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showCategoryMenu(FormFieldState<String> field) async {
    final anchorBox =
        _categoryAnchorKey.currentContext?.findRenderObject() as RenderBox?;
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (anchorBox == null || overlayBox == null) {
      return;
    }

    FocusScope.of(context).unfocus();

    final anchorOffset = anchorBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    final anchorSize = anchorBox.size;
    const gap = 4.0;
    const screenPadding = 8.0;
    final contentHeight = TransactionModel.categories.length * 52.0 + 12.0;
    final spaceBelow =
        overlayBox.size.height -
        (anchorOffset.dy + anchorSize.height) -
        gap -
        screenPadding;
    final spaceAbove = anchorOffset.dy - gap - screenPadding;
    final showBelow =
        spaceBelow >= math.min(contentHeight, 220.0) ||
        spaceBelow >= spaceAbove;
    final availableHeight = math.max(
      96.0,
      math.min(contentHeight, showBelow ? spaceBelow : spaceAbove),
    );
    final position = showBelow
        ? RelativeRect.fromLTRB(
            anchorOffset.dx,
            anchorOffset.dy + anchorSize.height + gap,
            overlayBox.size.width - anchorOffset.dx - anchorSize.width,
            overlayBox.size.height -
                (anchorOffset.dy + anchorSize.height + gap),
          )
        : RelativeRect.fromLTRB(
            anchorOffset.dx,
            math.max(screenPadding, anchorOffset.dy - gap - availableHeight),
            overlayBox.size.width - anchorOffset.dx - anchorSize.width,
            overlayBox.size.height - (anchorOffset.dy - gap),
          );

    final selected = await showMenu<String>(
      context: context,
      position: position,
      constraints: BoxConstraints(
        minWidth: anchorSize.width,
        maxWidth: anchorSize.width,
        maxHeight: availableHeight,
      ),
      menuPadding: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      color: Theme.of(context).colorScheme.surface,
      elevation: 6,
      items: [
        for (final category in TransactionModel.categories)
          PopupMenuItem<String>(
            value: category,
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: _categoryOption(context, category),
          ),
      ],
    );

    if (!mounted || selected == null) {
      return;
    }
    setState(() => _category = selected);
    field.didChange(selected);
  }

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<ThemeProvider?>();
    final currencyCode = preferences?.displayCurrencyCode ?? 'IDR';
    if (_editing != null &&
        !_amountTouched &&
        _amountDisplayCurrency != currencyCode &&
        !_pendingAmountRefresh) {
      _pendingAmountRefresh = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pendingAmountRefresh = false;
        if (!mounted || _amountTouched) return;
        final rate = preferences?.displayExchangeRate ?? 1;
        _amountController.text = (_editing!.amount * rate).toStringAsFixed(
          _decimalDigits(currencyCode),
        );
        _amountDisplayCurrency = currencyCode;
        setState(() {});
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Transaksi' : 'Tambah Transaksi'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('transaction-title'),
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Judul',
                    hintText: 'Contoh: Makan siang warteg',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Judul wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('transaction-amount'),
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: (_) => _amountTouched = true,
                  decoration: InputDecoration(
                    labelText: 'Nominal',
                    prefixText: CurrencyFormatter.currencySymbol(currencyCode),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Nominal wajib diisi';
                    }
                    final amount = _parseAmountOrNull(value);
                    if (amount == null || amount <= 0) {
                      return 'Nominal harus lebih dari 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: TransactionModel.typeExpense,
                      label: Text('Pengeluaran'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                    ButtonSegment(
                      value: TransactionModel.typeIncome,
                      label: Text('Pemasukan'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _type = selection.first;
                      if (_type == TransactionModel.typeExpense &&
                          (_category == null || _category!.isEmpty)) {
                        _category = TransactionModel.categories.first;
                      }
                    });
                    _categoryFieldKey.currentState?.didChange(_category);
                  },
                ),
                const SizedBox(height: 16),
                if (_type == TransactionModel.typeExpense) ...[
                  FormField<String>(
                    key: _categoryFieldKey,
                    initialValue: _category,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Kategori wajib dipilih';
                      }
                      return null;
                    },
                    builder: (field) {
                      final isEmpty = _category == null || _category!.isEmpty;
                      return KeyedSubtree(
                        key: _categoryAnchorKey,
                        child: InkWell(
                          key: const ValueKey('transaction-category'),
                          onTap: () => _showCategoryMenu(field),
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          child: InputDecorator(
                            isEmpty: isEmpty,
                            decoration: InputDecoration(
                              labelText: 'Kategori',
                              hintText: 'Pilih kategori',
                              errorText: field.errorText,
                              suffixIcon: Icon(
                                Icons.expand_more_rounded,
                                color: AppColors.textSecondaryOf(context),
                              ),
                            ),
                            child: Text(
                              _category ?? '',
                              style: AppType.body.copyWith(
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                InkWell(
                  key: const ValueKey('transaction-date'),
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal',
                      suffixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(
                      _dateLabel,
                      style: AppType.body.copyWith(
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('transaction-note'),
                  controller: _noteController,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const ValueKey('transaction-save'),
                  onPressed: _isSaving ? null : _save,
                  child: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _parseAmount(String value) => _parseAmountOrNull(value)!;

  double? _parseAmountOrNull(String? value) {
    if (value == null) return null;
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  int _decimalDigits(String currencyCode) =>
      {'IDR', 'JPY', 'KRW'}.contains(currencyCode) ? 0 : 2;
}
