import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/screens/order_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// An enum to represent our different payment methods
enum PaymentMethod { card, gcash, bank }

class PaymentScreen extends StatefulWidget {
  final double totalAmount; // We pass the final VAT-inclusive total

  const PaymentScreen({super.key, required this.totalAmount});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod _selectedMethod = PaymentMethod.card; 
  bool _isLoading = false;

  String _getMethodName(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.card:
        return 'Credit/Debit Card';
      case PaymentMethod.gcash:
        return 'GCash';
      case PaymentMethod.bank:
        return 'Bank Transfer';
    }
  }

  // The function that simulates payment and places the order (M16)
  Future<void> _processPaymentAndPlaceOrder() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. MOCK PAYMENT: Simulate an API call delay
      await Future.delayed(const Duration(seconds: 3));

      // 2. PLACE ORDER
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      await cartProvider.placeOrder();

      // 3. CLEAR CART
      await cartProvider.clearCart();

      // 4. NAVIGATE
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const OrderSuccessScreen(),
          ),
          (route) => false, // Clear all screens
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Summary Card
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Final Total:',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '₱${widget.totalAmount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Select a Payment Method:',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          
          // 2. Payment Options (Radio List Tiles)
          Expanded(
            child: ListView(
              children: PaymentMethod.values.map((method) {
                return RadioListTile<PaymentMethod>(
                  title: Text(_getMethodName(method)),
                  value: method,
                  groupValue: _selectedMethod,
                  onChanged: _isLoading ? null : (PaymentMethod? value) {
                    setState(() {
                      _selectedMethod = value!;
                    });
                  },
                );
              }).toList(),
            ),
          ),
          
          // 3. Pay Now Button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: _isLoading ? null : _processPaymentAndPlaceOrder,
              child: _isLoading
                  ? const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    )
                  : const Text('Pay Now'),
            ),
          ),
        ],
      ),
    );
  }
}