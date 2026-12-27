import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_strings.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';
import '../../models/models.dart';
import '../../widgets/auth_screens.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/language_picker.dart';

/// Salary-based Labor App.
/// - One-time Name + Password login (stays signed in across launches).
/// - Workers are paid a monthly salary (NOT per piece).
/// - Work entries are strictly limited to assigned scope (Cutting / Assembly / Both).
class LaborHomeScreen extends StatefulWidget {
  const LaborHomeScreen({super.key, this.skipAuthForTest = false});

  final bool skipAuthForTest;

  @override
  State<LaborHomeScreen> createState() => _LaborHomeScreenState();
}

class _LaborHomeScreenState extends State<LaborHomeScreen> {
  int _index = 0;

  String _selectedStage = WorkEntry.allowedStages.first;
  final TextEditingController _qtyCtrl = TextEditingController();
  final TextEditingController _rejectCtrl = TextEditingController(text: '0');
  final TextEditingController _notesCtrl = TextEditingController();

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _rejectCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();

    if (!widget.skipAuthForTest && store.isRestoringSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!widget.skipAuthForTest && !store.laborAuthenticated) {
      return LaborPasswordLoginScreen(
        onSignIn: (name, password) =>
            store.signInLabor(name: name, password: password),
        onLiveSignIn: store.isLiveFirebase
            ? (name, password) =>
                store.signInLaborLive(name: name, password: password)
            : null,
      );
    }

    final worker = store.userById(store.activeLaborId);
    if (worker == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final summary = store.summaryForParty(PartyType.labor, worker.id);
    final entries = store.workEntriesForLabor(worker.id);
    final rows = store.ledgerRowsWithBalance(PartyType.labor, worker.id);

    final tabs = [
      _buildLogWorkTab(context, store, worker, summary),
      _buildHistoryTab(entries),
      _buildMyLedgerTab(worker, summary, rows),
    ];

    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(worker.name),
            Text(
              '${s.salariedStaff} · ${formatInr(worker.monthlySalary)} / month',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.inkSecondary,
              ),
            ),
          ],
        ),
        actions: [
          const LanguageCornerButton(),
          if (!widget.skipAuthForTest)
            IconButton(
              tooltip: s.signOut,
              icon: const Icon(Icons.logout_rounded, size: 20),
              onPressed: () => store.signOutLabor(),
            ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.add_task_outlined),
            selectedIcon: const Icon(Icons.add_task_rounded),
            label: s.tabLogWork,
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_outlined),
            selectedIcon: const Icon(Icons.history_rounded),
            label: s.tabHistory,
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
            label: s.tabMyLedger,
          ),
        ],
      ),
    );
  }

  Widget _buildLogWorkTab(
    BuildContext context,
    AppStore store,
    AppUser worker,
    LedgerSummary summary,
  ) {
    final allowedStages = worker.assignedWork.allowedStages;
    if (!allowedStages.contains(_selectedStage)) {
      _selectedStage = allowedStages.first;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        LedgerSummaryBanner(
          eyebrow: 'SALARY BALANCE DUE',
          chargedLabel: 'Salary',
          paidLabel: 'Paid / Adv',
          summary: summary,
          accentColor: AppTheme.laborDark,
          secondaryColor: AppTheme.accent,
        ),
        const SizedBox(height: 18),
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.successBg,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.precision_manufacturing_rounded,
                      color: AppTheme.accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Log Today's Work",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                          ),
                        ),
                        Text(
                          'Assigned: ${worker.assignedWork.label} · Verified by Owner',
                          style: const TextStyle(fontSize: 11.5, color: AppTheme.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                allowedStages.length == 1
                    ? 'ASSIGNED WORK (FIXED)'
                    : 'SELECT WORK (BOTH ASSIGNED)',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkMuted,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: allowedStages.map((stage) {
                  final active = stage == _selectedStage;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: (allowedStages.length > 1 &&
                                stage == allowedStages.first)
                            ? 8
                            : 0,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _selectedStage = stage),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: active ? AppTheme.successBg : AppTheme.canvas,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active ? AppTheme.accent : AppTheme.border,
                              width: active ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                stage == 'Assembly'
                                    ? Icons.build_circle_outlined
                                    : Icons.content_cut_rounded,
                                color: active
                                    ? AppTheme.laborDark
                                    : AppTheme.inkSecondary,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                stage,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: active
                                      ? AppTheme.laborDark
                                      : AppTheme.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Pieces Done',
                        hintText: '100',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _rejectCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Defective'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [100, 250, 500, 1000]
                    .map(
                      (q) => ActionChip(
                        label: Text('$q pcs', style: const TextStyle(fontSize: 11.5)),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _qtyCtrl.text = '$q'),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'e.g., Clear visor batch',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppTheme.accent),
                onPressed: () {
                  final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
                  final rejected = int.tryParse(_rejectCtrl.text.trim()) ?? 0;
                  if (qty <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Enter how many pieces you completed.'),
                      ),
                    );
                    return;
                  }
                  store.submitWorkEntry(
                    laborId: worker.id,
                    stage: _selectedStage,
                    qty: qty,
                    rejectedQty: rejected,
                    notes: _notesCtrl.text.trim(),
                  );
                  _qtyCtrl.clear();
                  _rejectCtrl.text = '0';
                  _notesCtrl.clear();
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Production log sent to Owner!'),
                    ),
                  );
                },
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Submit Production Log'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(List<WorkEntry> entries) {
    if (entries.isEmpty) {
      return const EmptyState(
        icon: Icons.history,
        message: 'No production logs yet.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        const SectionHeader(title: 'My Production History'),
        ...entries.map(
          (e) => SurfaceCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: e.status == EntryStatus.approved
                        ? AppTheme.successBg
                        : AppTheme.amberBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    e.stage == 'Assembly'
                        ? Icons.build_circle_outlined
                        : Icons.content_cut_rounded,
                    color: e.status == EntryStatus.approved
                        ? AppTheme.success
                        : AppTheme.amber,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${e.stage} · ${e.netGoodQty} good pcs',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${formatDateTime(e.createdAt)} · Defective: ${e.rejectedQty}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.fromEntry(e.status),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMyLedgerTab(
    AppUser worker,
    LedgerSummary summary,
    List<LedgerRowWithBalance> rows,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        LedgerSummaryBanner(
          eyebrow: 'SALARY BALANCE DUE (${formatInr(worker.monthlySalary)}/mo)',
          chargedLabel: 'Salary',
          paidLabel: 'Paid / Adv',
          summary: summary,
          accentColor: AppTheme.laborDark,
          secondaryColor: AppTheme.accent,
        ),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Salary Ledger (Read-Only)'),
        ErpLedgerTable(
          rows: rows,
          plusLabel: '+ Salary Credited',
          minusLabel: '− Paid / Advance',
        ),
      ],
    );
  }
}
