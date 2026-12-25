import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/common_widgets.dart';

/// Owner Labor Management:
/// - Salary-based workers (monthly salary, NOT per-piece)
/// - Production logs limited strictly to Assembly & Cutting
class OwnerLaborTab extends StatelessWidget {
  const OwnerLaborTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final pending = store.pendingWorkEntries;
    final workers = store.workers;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        SectionHeader(
          title: 'Pending Logs (Assembly / Cutting)',
          trailing: TextButton.icon(
            onPressed: () => _showAddWorkerDialog(context, store),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            icon: const Icon(Icons.person_add_outlined, size: 17),
            label: const Text('Add Worker'),
          ),
        ),
        if (pending.isEmpty)
          const SurfaceCard(
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: AppTheme.success),
                SizedBox(width: 10),
                Text(
                  'All production logs are verified!',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          )
        else
          ...pending.map(
            (w) => SurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              color: const Color(0xFFFFFDF7),
              borderColor: const Color(0xFFFDE68A),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${w.laborName} · ${w.stage}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                      StatusBadge.fromEntry(w.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Logged ${w.qty} pcs · Defective ${w.rejectedQty} · Good ${w.netGoodQty} pcs',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                  if (w.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Note: ${w.notes}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => store.reviewWorkEntry(w.id, false),
                          style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                          child: const Text('Reject'),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: AppTheme.accent),
                          onPressed: () {
                            store.reviewWorkEntry(w.id, true);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Verified ${w.netGoodQty} pcs ${w.stage} by ${w.laborName}.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Verify Output'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Salaried Staff'),
        ...workers.map((worker) {
          final summary = store.summaryForParty(PartyType.labor, worker.id);
          return SurfaceCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.successBg,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Center(
                        child: Text(
                          worker.name.isNotEmpty ? worker.name[0].toUpperCase() : 'W',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            color: AppTheme.accent,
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
                            worker.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Work: ${worker.assignedWork.label} · ${formatInr(worker.monthlySalary)}/mo · Paid ${formatInr(summary.totalPaid)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    PopupMenuButton<LaborWorkScope>(
                      onSelected: (scope) =>
                          store.updateWorkerWorkScope(worker.id, scope),
                      itemBuilder: (context) => LaborWorkScope.values
                          .map(
                            (s) => PopupMenuItem(
                              value: s,
                              child: Text('Work: ${s.label}'),
                            ),
                          )
                          .toList(),
                      child: Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.tune_rounded, size: 15),
                        label: Text(
                          worker.assignedWork.label,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _showCreditSalaryDialog(context, store, worker),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Credit Salary (+)'),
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

  void _showCreditSalaryDialog(
    BuildContext context,
    AppStore store,
    AppUser worker,
  ) {
    final amountCtrl =
        TextEditingController(text: worker.monthlySalary.toStringAsFixed(0));
    final monthCtrl = TextEditingController(text: 'Jan 2027');

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Credit Salary — ${worker.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: monthCtrl,
              decoration: const InputDecoration(labelText: 'Month Label'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Salary Amount (+)',
                prefixText: '₹ ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.accent),
            onPressed: () {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              store.creditMonthlySalary(
                laborId: worker.id,
                amount: amt,
                monthLabel: monthCtrl.text.trim(),
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Credited +${formatInr(amt)} to ${worker.name}.'),
                ),
              );
            },
            child: const Text('Credit Salary'),
          ),
        ],
      ),
    );
  }

  void _showAddWorkerDialog(BuildContext context, AppStore store) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final salaryCtrl = TextEditingController(text: '15000');
    LaborWorkScope selectedScope = LaborWorkScope.cutting;

    showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add Salaried Worker'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Worker Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passwordCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Login Password',
                    hintText: 'Default: firstname123',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: salaryCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Monthly Salary (₹)',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<LaborWorkScope>(
                  initialValue: selectedScope,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Predefined Work'),
                  items: LaborWorkScope.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setState(() => selectedScope = v ?? LaborWorkScope.both),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final salary = double.tryParse(salaryCtrl.text.trim()) ?? 0;
                if (nameCtrl.text.trim().isEmpty || salary <= 0) return;
                final err = await store.addWorkerLive(
                  name: nameCtrl.text,
                  phone: phoneCtrl.text,
                  monthlySalary: salary,
                  assignedWork: selectedScope,
                  password: passwordCtrl.text,
                );
                if (!context.mounted) return;
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err)),
                  );
                  return;
                }
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}
