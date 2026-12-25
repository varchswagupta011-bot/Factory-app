import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import 'customer_rates_screen.dart';

class OwnerLedgersTab extends StatefulWidget {
  const OwnerLedgersTab({super.key});

  @override
  State<OwnerLedgersTab> createState() => _OwnerLedgersTabState();
}

class _OwnerLedgersTabState extends State<OwnerLedgersTab> {
  PartyType _selectedType = PartyType.customer;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final isCustomer = _selectedType == PartyType.customer;
    final list = isCustomer ? store.customers : store.workers;
    final totalDue =
        isCustomer ? store.totalCustomerReceivable : store.totalLaborPayable;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        SegmentedButton<PartyType>(
          segments: const [
            ButtonSegment(
              value: PartyType.customer,
              label: Text('Customers'),
              icon: Icon(Icons.storefront_outlined, size: 18),
            ),
            ButtonSegment(
              value: PartyType.labor,
              label: Text('Labor'),
              icon: Icon(Icons.engineering_outlined, size: 18),
            ),
          ],
          selected: {_selectedType},
          onSelectionChanged: (set) => setState(() => _selectedType = set.first),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isCustomer ? AppTheme.primary : AppTheme.laborDark,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCustomer ? 'TOTAL RECEIVABLE' : 'TOTAL SALARY PAYABLE',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatInr(totalDue),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionHeader(title: isCustomer ? 'Customer Ledgers' : 'Labor Ledgers'),
        ...list.map((person) {
          final summary = store.summaryForParty(_selectedType, person.id);
          final color = isCustomer ? AppTheme.ownerAccent : AppTheme.accent;
          final bg = isCustomer ? AppTheme.infoBg : AppTheme.successBg;

          return SurfaceCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PartyLedgerDetailScreen(
                  partyType: _selectedType,
                  partyId: person.id,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: Text(
                      person.name.isNotEmpty ? person.name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.name.isEmpty ? person.email : person.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '+ ${formatInr(summary.totalCharged)}  ·  − ${formatInr(summary.totalPaid)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.inkSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'DUE',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.inkMuted,
                      ),
                    ),
                    Text(
                      formatInr(summary.balanceDue),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: summary.balanceDue > 0
                            ? const Color(0xFFB45309)
                            : AppTheme.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class PartyLedgerDetailScreen extends StatelessWidget {
  const PartyLedgerDetailScreen({
    super.key,
    required this.partyType,
    required this.partyId,
  });

  final PartyType partyType;
  final String partyId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final person = store.userById(partyId)!;
    final summary = store.summaryForParty(partyType, partyId);
    final rows = store.ledgerRowsWithBalance(partyType, partyId);
    final isCustomer = partyType == PartyType.customer;

    return Scaffold(
      appBar: AppBar(
        title: Text('${person.name} Ledger'),
        actions: [
          if (isCustomer)
            IconButton(
              tooltip: 'Edit Custom Rates',
              icon: const Icon(Icons.price_change_outlined),
              onPressed: () => _showCustomRatesDialog(context, store, person),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          LedgerSummaryBanner(
            eyebrow: isCustomer ? 'CUSTOMER BALANCE DUE' : 'SALARY BALANCE DUE',
            chargedLabel: isCustomer ? 'Billed' : 'Salary',
            paidLabel: isCustomer ? 'Received' : 'Paid/Adv',
            summary: summary,
            accentColor: isCustomer ? AppTheme.primary : AppTheme.laborDark,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _showRecordPaymentDialog(
                  context,
                  store,
                  person,
                  isCustomer,
                  isAdvance: false,
                ),
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: Text(isCustomer ? 'Record Payment (−)' : 'Pay Salary (−)'),
              ),
              if (!isCustomer) ...[
                OutlinedButton.icon(
                  onPressed: () => _showRecordPaymentDialog(
                    context,
                    store,
                    person,
                    false,
                    isAdvance: true,
                  ),
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: const Text('Advance (−)'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    store.creditMonthlySalary(
                      laborId: person.id,
                      amount: person.monthlySalary,
                      monthLabel: 'New Month',
                    );
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Credit Salary (+)'),
                ),
              ],
              if (isCustomer)
                OutlinedButton.icon(
                  onPressed: () => _showCustomRatesDialog(context, store, person),
                  icon: const Icon(Icons.price_change_outlined, size: 18),
                  label: const Text('Custom Rates'),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'General Ledger Statement'),
          ErpLedgerTable(
            rows: rows,
            plusLabel: isCustomer ? '+ Invoice / Bill' : '+ Salary Credited',
            minusLabel: isCustomer ? '− Payment Received' : '− Paid / Advance',
          ),
        ],
      ),
    );
  }

  void _showRecordPaymentDialog(
    BuildContext context,
    AppStore store,
    AppUser person,
    bool isCustomer, {
    required bool isAdvance,
  }) {
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    PaymentMode mode = PaymentMode.upi;

    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            isCustomer
                ? 'Receive Payment (−)'
                : (isAdvance ? 'Give Advance (−)' : 'Pay Salary (−)'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<PaymentMode>(
                initialValue: mode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment Mode'),
                items: PaymentMode.values
                    .map(
                      (m) => DropdownMenuItem(
                        value: m,
                        child: Text(m.name.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => mode = val ?? PaymentMode.upi),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'e.g., Installment #2',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount <= 0) return;
                if (isCustomer) {
                  store.recordCustomerPayment(
                    customerId: person.id,
                    amount: amount,
                    mode: mode,
                    notes: notesCtrl.text.trim(),
                  );
                } else {
                  store.recordLaborPayment(
                    laborId: person.id,
                    amount: amount,
                    mode: mode,
                    isAdvance: isAdvance,
                    notes: notesCtrl.text.trim(),
                  );
                }
                Navigator.pop(context);
              },
              child: const Text('Save Entry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomRatesDialog(
    BuildContext context,
    AppStore store,
    AppUser customer,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerRatesScreen(initialCustomerId: customer.id),
      ),
    );
  }
}
