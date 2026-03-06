import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:remindskuyy/core/routing/app_router.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';

class DebtFormPage extends StatefulWidget {
  const DebtFormPage({super.key, required this.controller, this.initial});

  final DebtController controller;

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
  bool _isSaving = false;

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

  Future<void> _submit() async {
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

    setState(() {
      _isSaving = true;
    });

    try {
      if (_isEdit) {
        await widget.controller.updateDebt(result);
      } else {
        await widget.controller.addDebt(result);
      }

      if (!mounted) {
        return;
      }

      context.go(AppRouter.debtsPath);
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan reminder.')),
      );
      setState(() {
        _isSaving = false;
      });
    }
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
    final colorScheme = Theme.of(context).colorScheme;
    final loanDateText = _loanDate == null
        ? 'Pilih tanggal pinjam'
        : formatDate(_loanDate!);

    return Scaffold(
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
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          IconButton.filledTonal(
                            onPressed: _isSaving
                                ? null
                                : () => context.go(AppRouter.debtsPath),
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _isEdit
                                  ? 'Edit data cicilan'
                                  : 'Tambah data cicilan',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _RevealFormSection(
                      delay: 0,
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          gradient: LinearGradient(
                            colors: [
                              colorScheme.surface,
                              colorScheme.primary.withValues(alpha: 0.08),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isEdit ? 'Edit Reminder' : 'Tambah Reminder',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isEdit
                                  ? 'Perbarui detail cicilan agar reminder tetap akurat.'
                                  : 'Isi detail pinjaman baru. Sistem akan membuat daftar cicilan sesuai tenor bulanan.',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Chip(
                                  avatar: const Icon(
                                    Icons.calendar_month_rounded,
                                    size: 18,
                                  ),
                                  label: Text(loanDateText),
                                ),
                                Chip(
                                  avatar: const Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _monthlyCostController.text.trim().isEmpty
                                        ? 'Nominal per bulan'
                                        : formatRupiah(
                                            double.tryParse(
                                                  _monthlyCostController.text
                                                      .replaceAll(',', '.'),
                                                ) ??
                                                0,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _RevealFormSection(
                      delay: 80,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Detail pinjaman',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                initialValue: _platform,
                                dropdownColor: colorScheme.surface,
                                iconEnabledColor: colorScheme.onSurfaceVariant,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(color: colorScheme.onSurface),
                                borderRadius: BorderRadius.circular(20),
                                decoration: const InputDecoration(
                                  labelText: 'Platform',
                                ),
                                items: _platformOptions
                                    .map(
                                      (platform) => DropdownMenuItem<String>(
                                        value: platform,
                                        child: Text(
                                          platform,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(
                                                color: colorScheme.onSurface,
                                              ),
                                        ),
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
                                textInputAction: TextInputAction.next,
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
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _RevealFormSection(
                      delay: 140,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nominal & jadwal',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _monthlyCostController,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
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
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _tenorController,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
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
                              OutlinedButton.icon(
                                onPressed: _pickLoanDate,
                                icon: const Icon(Icons.calendar_today_outlined),
                                label: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(loanDateText),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _RevealFormSection(
                      delay: 200,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Catatan tambahan',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _noteController,
                                minLines: 2,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  labelText: 'Catatan (opsional)',
                                  hintText: 'Contoh: Setiap tanggal 10',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _RevealFormSection(
                      delay: 260,
                      child: SizedBox(
                        height: 54,
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _submit,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            _isSaving
                                ? 'Menyimpan...'
                                : _isEdit
                                ? 'Simpan Perubahan'
                                : 'Simpan & Buat Cicilan',
                          ),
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

class _RevealFormSection extends StatelessWidget {
  const _RevealFormSection({required this.child, required this.delay});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, animatedChild) {
        final opacity = Curves.easeOut.transform(value);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, (1 - opacity) * 16),
            child: animatedChild,
          ),
        );
      },
      child: child,
    );
  }
}
