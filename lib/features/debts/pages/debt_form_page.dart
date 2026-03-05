import 'package:flutter/material.dart';
import 'package:remindskuyy/data/models/debt_item.dart';

class DebtFormPage extends StatefulWidget {
  const DebtFormPage({super.key, this.initial});

  final DebtItem? initial;

  @override
  State<DebtFormPage> createState() => _DebtFormPageState();
}

class _DebtFormPageState extends State<DebtFormPage> {
  static const List<String> _platformOptions = [
    'Shopee PayLater',
    'Shopee Pinjam',
    'GoPay Later',
    'GoPay Pinjam',
    'Kredivo',
    'Akulaku',
    'Lainnya',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _debtorController;
  late final TextEditingController _monthlyCostController;
  late final TextEditingController _tenorController;
  late final TextEditingController _noteController;

  DateTime? _loanDate;
  String? _platform;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    _debtorController = TextEditingController(
      text: widget.initial?.debtorName ?? '',
    );
    _monthlyCostController = TextEditingController(
      text: widget.initial == null
          ? ''
          : widget.initial!.monthlyCost.toStringAsFixed(0),
    );
    _tenorController = TextEditingController(
      text: widget.initial == null ? '1' : '${widget.initial!.tenorMonths}',
    );
    _noteController = TextEditingController(text: widget.initial?.note ?? '');
    _loanDate = widget.initial?.loanDate;
    _platform = widget.initial?.platform ?? _platformOptions.first;
  }

  @override
  void dispose() {
    _debtorController.dispose();
    _monthlyCostController.dispose();
    _tenorController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickLoanDate() async {
    final now = DateTime.now();
    final initialDate = _loanDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _loanDate = DateTime(picked.year, picked.month, picked.day, 9);
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_loanDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tanggal pinjam dulu ya.')),
      );
      return;
    }

    final monthlyCost = double.tryParse(
      _monthlyCostController.text.replaceAll(',', '.'),
    );
    if (monthlyCost == null || monthlyCost <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biaya per bulan tidak valid.')),
      );
      return;
    }

    final tenor = int.tryParse(_tenorController.text);
    if (tenor == null || tenor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tenor harus lebih dari 0 bulan.')),
      );
      return;
    }

    final result = DebtItem(
      id: widget.initial?.id ?? '',
      platform: _platform!,
      debtorName: _debtorController.text.trim(),
      amount: monthlyCost,
      loanDate: _loanDate!,
      tenorMonths: tenor,
      installmentNumber: widget.initial?.installmentNumber ?? 1,
      monthlyCost: monthlyCost,
      dueDate: _loanDate!,
      createdAt: widget.initial?.createdAt ?? DateTime.now(),
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      isPaid: widget.initial?.isPaid ?? false,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth >= 900 ? 28.0 : 16.0;
    final contentMaxWidth = screenWidth >= 1100
        ? 760.0
        : screenWidth >= 700
        ? 620.0
        : double.infinity;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Reminder' : 'Tambah Reminder'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: contentMaxWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                12,
                horizontalPadding,
                24,
              ),
              child: Form(
                key: _formKey,
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Text(
                      _isEdit
                          ? 'Perbarui detail pengingat cicilan'
                          : 'Isi detail pinjaman baru',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sistem akan membuat pencatatan otomatis sesuai tenor bulanan.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _platform,
                      decoration: const InputDecoration(labelText: 'Platform'),
                      items: _platformOptions
                          .map(
                            (platform) => DropdownMenuItem<String>(
                              value: platform,
                              child: Text(platform),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _platform = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Platform wajib dipilih';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _debtorController,
                      decoration: const InputDecoration(
                        labelText: 'Nama/keterangan tagihan',
                        hintText: 'Contoh: Cicilan Laptop',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Keterangan wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _monthlyCostController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Biaya per bulan',
                        hintText: 'Contoh: 350000',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Biaya per bulan wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _tenorController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Tenor (bulan)',
                        hintText: 'Contoh: 6',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Tenor wajib diisi';
                        }
                        final parsedTenor = int.tryParse(value);
                        if (parsedTenor == null || parsedTenor <= 0) {
                          return 'Tenor tidak valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: _pickLoanDate,
                      borderRadius: BorderRadius.circular(8),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Tanggal pinjam',
                        ),
                        child: Text(
                          _loanDate == null
                              ? 'Pilih tanggal'
                              : '${_loanDate!.day.toString().padLeft(2, '0')}/${_loanDate!.month.toString().padLeft(2, '0')}/${_loanDate!.year}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _noteController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        hintText: 'Contoh: Setiap tanggal 10',
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _submit,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(
                          _isEdit
                              ? 'Simpan Perubahan'
                              : 'Simpan & Buat Cicilan',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
