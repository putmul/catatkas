import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/transaction_model.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/currency_formatter.dart';

class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({super.key});

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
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
                    border: OutlineInputBorder(),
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
                    border: OutlineInputBorder(),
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
                  },
                ),
                const SizedBox(height: 16),
                if (_type == TransactionModel.typeExpense) ...[
                  DropdownButtonFormField<String>(
                    key: const ValueKey('transaction-category'),
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    items: TransactionModel.categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _category = value),
                    validator: (value) {
                      if (value == null) {
                        return 'Kategori wajib dipilih';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(_dateLabel),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    foregroundColor: Theme.of(context).colorScheme.primary,
                    alignment: Alignment.centerLeft,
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
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const ValueKey('transaction-save'),
                  onPressed: _isSaving ? null : _save,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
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
