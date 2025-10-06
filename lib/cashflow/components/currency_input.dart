import 'package:flutter/material.dart';
import 'package:dev_buddy/services/cashflow_service.dart';

class CurrencyInput extends StatefulWidget {
  final TextEditingController controller;
  final Function(String)? onQuickAmountSelected;

  const CurrencyInput({
    Key? key,
    required this.controller,
    this.onQuickAmountSelected,
  }) : super(key: key);

  @override
  State<CurrencyInput> createState() => _CurrencyInputState();
}

class _CurrencyInputState extends State<CurrencyInput> {
  final FocusNode _focusNode = FocusNode();
  final List<String> _quickAmounts = [
    '1,000',
    '2,000',
    '5,000',
    '10,000',
    '50,000',
    '100,000',
    '1,000,000'
  ];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_formatCurrency);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_formatCurrency);
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _formatCurrency() {
    if (!_focusNode.hasFocus) return;

    final text = widget.controller.text;
    if (text.isEmpty) return;

    // Remove "Rp " prefix and any non-digit characters
    final cleanText = text.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanText.isEmpty) return;

    final amount = double.tryParse(cleanText) ?? 0;
    if (amount == 0) return;

    final formatted = CashflowService.formatCurrency(amount);
    if (formatted != text) {
      widget.controller.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _formatCurrency();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Amount',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          focusNode: _focusNode,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            prefixText: 'Rp ',
            prefixStyle: TextStyle(
              fontSize: 16,
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
            ),
            hintText: '0',
            border: const OutlineInputBorder(),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(context).primaryColor.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(context).primaryColor,
                width: 2,
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter an amount';
            }
            // Remove "Rp " prefix and any non-digit characters for validation
            final cleanValue = value.replaceAll(RegExp(r'[^\d]'), '');
            if (cleanValue.isEmpty) {
              return 'Please enter a valid amount';
            }
            final amount = double.tryParse(cleanValue) ?? 0;
            if (amount <= 0) {
              return 'Amount must be greater than 0';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildQuickAmountButtons(),
      ],
    );
  }

  Widget _buildQuickAmountButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Amount',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _quickAmounts.map((amount) {
            return InkWell(
              onTap: () {
                // Clean the amount and format with proper currency
                final cleanAmount = amount.replaceAll(RegExp(r'[^\d]'), '');
                final amountValue = double.tryParse(cleanAmount) ?? 0;
                final formattedAmount = CashflowService.formatCurrency(amountValue);
                widget.controller.text = formattedAmount;
                if (widget.onQuickAmountSelected != null) {
                  widget.onQuickAmountSelected!(formattedAmount);
                }
              },
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: Theme.of(context).primaryColor.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  'Rp $amount',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}