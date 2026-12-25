import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Search + Dropdown hybrid picker.
/// Looks like a clean dropdown field; tapping opens an instant-search bottom sheet
/// so owners can filter customers or visor products by name, phone, or SKU.
class SearchableDropdownField<T> extends StatelessWidget {
  const SearchableDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.itemTitle,
    required this.onChanged,
    this.value,
    this.itemSubtitle,
    this.searchHint = 'Search...',
    this.prefixIcon = Icons.search_rounded,
    this.placeholder = 'Select an option',
  });

  final String label;
  final List<T> items;
  final T? value;
  final String Function(T item) itemTitle;
  final String Function(T item)? itemSubtitle;
  final ValueChanged<T> onChanged;
  final String searchHint;
  final IconData prefixIcon;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final selectedText = value == null ? null : itemTitle(value as T);

    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () => _openPicker(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(prefixIcon, size: 19),
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
        child: Text(
          selectedText ?? placeholder,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selectedText == null ? FontWeight.w400 : FontWeight.w600,
            color: selectedText == null ? AppTheme.inkMuted : AppTheme.ink,
          ),
        ),
      ),
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    final result = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => _SearchSheet<T>(
        label: label,
        items: items,
        selected: value,
        itemTitle: itemTitle,
        itemSubtitle: itemSubtitle,
        searchHint: searchHint,
      ),
    );
    if (result != null) {
      onChanged(result);
    }
  }
}

class _SearchSheet<T> extends StatefulWidget {
  const _SearchSheet({
    required this.label,
    required this.items,
    required this.itemTitle,
    required this.searchHint,
    this.selected,
    this.itemSubtitle,
  });

  final String label;
  final List<T> items;
  final T? selected;
  final String Function(T item) itemTitle;
  final String Function(T item)? itemSubtitle;
  final String searchHint;

  @override
  State<_SearchSheet<T>> createState() => _SearchSheetState<T>();
}

class _SearchSheetState<T> extends State<_SearchSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = widget.items.where((item) {
      if (q.isEmpty) return true;
      final t = widget.itemTitle(item).toLowerCase();
      final s = widget.itemSubtitle?.call(item).toLowerCase() ?? '';
      return t.contains(q) || s.contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.62,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                autofocus: true,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No matching items found.',
                          style: TextStyle(color: AppTheme.inkMuted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isSelected = item == widget.selected;
                          final sub = widget.itemSubtitle?.call(item);
                          return ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 6),
                            title: Text(
                              widget.itemTitle(item),
                              style: TextStyle(
                                fontWeight:
                                    isSelected ? FontWeight.w800 : FontWeight.w600,
                                color: AppTheme.ink,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: sub == null
                                ? null
                                : Text(
                                    sub,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.inkSecondary,
                                    ),
                                  ),
                            trailing: isSelected
                                ? const Icon(Icons.check_circle_rounded,
                                    color: AppTheme.ownerAccent)
                                : null,
                            onTap: () => Navigator.pop(context, item),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
