import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// This is the CartItem model (from Module 9)
class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  // Convert to Map for JSON/Firestore
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  // Create from Map
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'],
      name: json['name'],
      price: json['price'],
      quantity: json['quantity'],
    );
  }
}

// This is the CartProvider, combining logic from Modules 9, 14, and 15
class CartProvider with ChangeNotifier {
  final List<CartItem> _items = [];
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? _userId;

  CartProvider() {
    // Listen to auth changes to get the userId
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        _userId = user.uid;
        _loadCart(); // Load cart from Firestore when user logs in
      } else {
        _userId = null;
        _items.clear(); // Clear cart when user logs out
        notifyListeners();
      }
    });
  }

  List<CartItem> get items => _items;

  // --- From Module 15: Price Getters ---

  // RENAME 'totalPrice' to 'subtotal'
  double get subtotal {
    double total = 0.0;
    for (var item in _items) {
      total += (item.price * item.quantity);
    }
    return total;
  }

  // ADD new getter for VAT (12%)
  double get vat {
    return subtotal * 0.12; // 12% of the subtotal
  }

  // ADD new getter for the FINAL total
  double get totalPriceWithVat {
    return subtotal + vat;
  }

  int get itemCount {
    return _items.fold(0, (total, item) => total + item.quantity);
  }

  // --- From Module 14: Updated addItem Function ---
  void addItem(String id, String name, double price, int quantity) {
    var index = _items.indexWhere((item) => item.id == id);

    if (index != -1) {
      // If YES: Add the new quantity to the existing quantity
      _items[index].quantity += quantity;
    } else {
      // If NO: Add the item with the specified quantity
      _items.add(CartItem(
        id: id,
        name: name,
        price: price,
        quantity: quantity,
      ));
    }

    _saveCart();
    notifyListeners();
  }

  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);
    _saveCart();
    notifyListeners();
  }

  Future<void> clearCart() async {
    _items.clear();
    await _saveCart();
    notifyListeners();
  }

  // --- From Module 15: Updated placeOrder Function ---
  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }

    try {
      final List<Map<String, dynamic>> cartData =
          _items.map((item) => item.toJson()).toList();

      // Get all our new calculated values
      final double sub = subtotal;
      final double v = vat;
      final double total = totalPriceWithVat;
      final int count = itemCount;

      // Update the data we save to Firestore
      await _firestore.collection('orders').add({
        'userId': _userId,
        'items': cartData,
        'subtotal': sub, // ADD THIS
        'vat': v, // ADD THIS
        'totalPrice': total, // This is now the VAT-inclusive price
        'itemCount': count,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error placing order: $e');
      throw e;
    }
  }

  // --- Firestore Cart Sync (Module 9) ---
  Future<void> _saveCart() async {
    if (_userId == null) return;
    try {
      final List<Map<String, dynamic>> cartData =
          _items.map((item) => item.toJson()).toList();
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('cart')
          .doc('current_cart')
          .set({'items': cartData});
    } catch (e) {
      print('Error saving cart: $e');
    }
  }

  Future<void> _loadCart() async {
    if (_userId == null) return;
    try {
      final doc = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('cart')
          .doc('current_cart')
          .get();

      if (doc.exists && doc.data() != null) {
        final List<dynamic> cartData = doc.data()!['items'];
        _items.clear();
        _items.addAll(
            cartData.map((item) => CartItem.fromJson(item)).toList());
        notifyListeners();
      }
    } catch (e) {
      print('Error loading cart: $e');
    }
  }
}