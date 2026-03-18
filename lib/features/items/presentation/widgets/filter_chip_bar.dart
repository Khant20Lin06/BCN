import 'package:flutter/material.dart';

class FilterChipBar extends StatelessWidget {
  const FilterChipBar({
    super.key,
    required this.itemGroups,
    required this.selectedItemGroup,
    required this.showDisabled,
    required this.onAllSelected,
    required this.onItemGroupChanged,
    required this.onDisabledSelected,
  });

  final List<String> itemGroups;
  final String? selectedItemGroup;
  final bool showDisabled;
  final VoidCallback onAllSelected;
  final ValueChanged<String?> onItemGroupChanged;
  final VoidCallback onDisabledSelected;

  @override
  Widget build(BuildContext context) {
    final TextStyle chipLabelStyle =
        Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ) ??
            const TextStyle(fontWeight: FontWeight.w700);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('All', style: chipLabelStyle),
              selected: !showDisabled && selectedItemGroup == null,
              onSelected: (_) => onAllSelected(),
            ),
          ),
          ...itemGroups.map(
            (String group) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(group, style: chipLabelStyle),
                selected: !showDisabled && selectedItemGroup == group,
                onSelected: (_) => onItemGroupChanged(group),
              ),
            ),
          ),
          ChoiceChip(
            label: Text('Disable', style: chipLabelStyle),
            selected: showDisabled,
            onSelected: (_) => onDisabledSelected(),
          ),
        ],
      ),
    );
  }
}
