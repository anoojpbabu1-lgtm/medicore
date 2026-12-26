import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// Prominent search bar with live suggestions and recent search chips.
class MedicineSearchBar extends StatefulWidget {
  const MedicineSearchBar({
    super.key,
    this.hintText = 'Search medicines, brands or generics...',
    this.initialValue = '',
    this.onSubmitted,
    this.onChanged,
    this.onFilterTap,
    this.showSuggestions = true,
  });

  final String hintText;
  final String initialValue;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFilterTap;
  final bool showSuggestions;

  @override
  State<MedicineSearchBar> createState() => _MedicineSearchBarState();
}

class _MedicineSearchBarState extends State<MedicineSearchBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _showDropdown = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant MedicineSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _controller.text) {
      _controller.text = widget.initialValue;
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() {
      _showDropdown = _focusNode.hasFocus && widget.showSuggestions;
    });
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submit(String query) {
    _focusNode.unfocus();
    setState(() => _showDropdown = false);
    if (widget.onSubmitted != null) {
      widget.onSubmitted!(query);
    } else {
      AppStateScope.of(context).openMedicines(initialQuery: query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final suggestions = state.searchSuggestions(_controller.text);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _focusNode.hasFocus ? AppColors.primary : AppColors.outline,
              width: _focusNode.hasFocus ? 1.5 : 1,
            ),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) {
                    setState(() {});
                    widget.onChanged?.call(value);
                  },
                  onSubmitted: _submit,
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    fillColor: Colors.transparent,
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              if (_controller.text.isNotEmpty)
                IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    _controller.clear();
                    widget.onChanged?.call('');
                    setState(() {});
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.secondaryText,
                  ),
                ),
              if (widget.onFilterTap != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: IconButton(
                    tooltip: 'Search filters',
                    onPressed: widget.onFilterTap,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(
                      Icons.tune_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_showDropdown && suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.outline),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Text(
                        _controller.text.trim().isEmpty
                            ? 'Recent Searches'
                            : 'Medicine Suggestions',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const Spacer(),
                      if (_controller.text.trim().isEmpty)
                        InkWell(
                          onTap: () {
                            state.clearRecentSearches();
                            setState(() {});
                          },
                          child: const Text(
                            'Clear',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                for (final term in suggestions)
                  ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: Icon(
                      _controller.text.trim().isEmpty
                          ? Icons.history_rounded
                          : Icons.medication_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      term,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryText,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.north_west_rounded,
                      size: 15,
                      color: AppColors.secondaryText,
                    ),
                    onTap: () {
                      _controller.text = term;
                      _submit(term);
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
