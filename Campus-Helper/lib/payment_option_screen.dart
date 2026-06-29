import './utils/api_client.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:provider/provider.dart';

import 'cart_provider.dart';
import 'auth_provider.dart';
import 'menu_api.dart';

const String BACKEND_BASE = 'https://campus-helper-backend-betaedition.onrender.com';

class PaymentOptionScreen extends StatefulWidget {
  final String canteen;
  final String canteenId;
  final Map<String, int> items;
  final int totalAmount;

  const PaymentOptionScreen({
    super.key,
    required this.canteen,
    required this.canteenId,
    required this.items,
    required this.totalAmount,
  });

  @override
  State<PaymentOptionScreen> createState() => _PaymentOptionScreenState();
}

class _PaymentOptionScreenState extends State<PaymentOptionScreen> {
  late Razorpay _razorpay;
  String? _currentOrderId;

  String _orderType = 'Takeaway';

  String? _selectedDeliveryLocation;
  final TextEditingController _otherLocationController = TextEditingController();
  final TextEditingController _instructionsController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  int _packagingFee = 0;
  int _platformFee = 0;
  int _deliveryFee = 0;

  final List<String> _kgpLocations = [
    'Ashutosh Mukherjee Hall',
    'Atal Bihari Vajpayee Hall',
    'Azad Hall - Back Gate',
    'Azad Hall - Front Gate',
    'B. C. Roy Hall',
    'B. R. Ambedkar Hall',
    'BCR Technology Hospital',
    'Gokhale Hall',
    'Homi Bhabha Hall',
    'J. C. Bose Hall',
    'Jnan Ghosh Stadium',
    'Lal Bahadur Shastri (LBS) Hall - Back Gate',
    'Lal Bahadur Shastri (LBS) Hall - Front Gate',
    'Lala Lajpat Rai (LLR) Hall',
    'Madan Mohan Malviya (MMM) Hall - Back Gate',
    'Madan Mohan Malviya (MMM) Hall - Front Gate',
    'Main Building',
    'Megnad Saha (MS) Hall',
    'Mother Teresa Hall',
    'Nehru Hall',
    'Patel Hall',
    'Radha Krishnan (RK) Hall',
    'Rajendra Prasad (RP) Hall',
    'Rani Laxmibai Hall',
    'Sarojini Naidu / Indira Gandhi Hall',
    'Savitribai Phule Hall',
    'Sister Nivedita Hall',
    'Takshashila Complex',
    'Tech Market',
    'Vidyasagar Hall',
    'Vikramshila Complex',
    'Zakir Hussain Hall',
    'Other (Type manually)',
  ];

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final phone = context.read<AuthProvider>().userPhone;
      if (phone.isNotEmpty) {
        _phoneController.text = phone;
      }
      _fetchPackagingFee();
      _fetchGlobalFees();
    });
  }

  Future<void> _fetchGlobalFees() async {
    try {
      final resp = await ApiClient.get(Uri.parse('$BACKEND_BASE/config'));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (mounted) {
          setState(() {
            _platformFee = data['platformFee'] ?? 0;
            _deliveryFee = data['deliveryFee'] ?? 0;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchPackagingFee() async {
    try {
      final canteens = await MenuApi.fetchCanteens();

      final myCanteen = canteens.firstWhere(
        (c) => c['name'] == widget.canteen,
        orElse: () => null,
      );
      if (myCanteen != null && mounted) {
        setState(() {
          _packagingFee = (myCanteen['packagingFee'] as num?)?.toInt() ?? 0;
        });
      }
    } catch (_) {}
  }

  int get _finalAmount {
    int fees = _platformFee;
    if (_orderType != 'Dine-in') {
      fees += _packagingFee;
    }
    if (_orderType == 'Delivery') {
      fees += _deliveryFee;
    }
    return widget.totalAmount + fees;
  }

  @override
  void dispose() {
    _razorpay.clear();
    _otherLocationController.dispose();
    _instructionsController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _createOrder() async {
    final auth = context.read<AuthProvider>();

    final resp = await ApiClient.post(
      Uri.parse('$BACKEND_BASE/order'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'canteen': widget.canteen,
        'canteenId': widget.canteenId,
        'items': widget.items,
        'totalAmount': widget.totalAmount, 
        'packagingFee': _orderType == 'Dine-in' ? 0 : _packagingFee,
        'platformFee': _platformFee,
        'deliveryFee': _orderType == 'Delivery' ? _deliveryFee : 0,
        'amount': _finalAmount, 
        'orderType': _orderType,

        'userId': auth.userId,
        'userName': auth.name,
        'userEmail': auth.email,
        'userHall': auth.hall,

        if (_orderType == 'Delivery') ...{
          'deliveryLocation': _selectedDeliveryLocation == 'Other (Type manually)' 
              ? _otherLocationController.text.trim()
              : _selectedDeliveryLocation,
        },
        'instructions': _instructionsController.text.trim(),
        'userPhone': _phoneController.text.trim(),
      }),
    );

    if (resp.statusCode == 200 || resp.statusCode == 201) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } else {
      throw Exception('Backend error ${resp.statusCode}');
    }
  }

  Future<void> _startRazorpayPayment(String orderId) async {
    final resp = await ApiClient.post(
      Uri.parse('$BACKEND_BASE/razorpay/create-order'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'orderId': orderId}),
    );

    final data = jsonDecode(resp.body);

    final options = {
      'key': data['key'],
      'amount': data['amount'],
      'currency': data['currency'],
      'name': 'Campus Helper',
      'description': '$_orderType at ${widget.canteen}',
      'order_id': data['razorpayOrderId'],
      'prefill': {'contact': '', 'email': ''},
      'method': {'upi': true},
    };

    _razorpay.open(options);
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    await ApiClient.post(
      Uri.parse('$BACKEND_BASE/razorpay/verify-payment'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'razorpay_payment_id': response.paymentId,
        'razorpay_order_id': response.orderId,
        'razorpay_signature': response.signature,
      }),
    );

    if (!mounted || _currentOrderId == null) return;
    Navigator.pop(context); 

    context.read<CartProvider>().clearCart(); 

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PendingPaymentScreen(
          orderId: _currentOrderId!,
          canteenName: widget.canteen,
          orderType: _orderType,
        ),
      ),
    );
  }

  void _onPaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment failed: ${response.message ?? 'Cancelled'}')),
    );
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('External Wallet: ${response.walletName}')),
    );
  }

  void _handlePay(BuildContext context) async {

    if (_orderType == 'Delivery') {
      if (_selectedDeliveryLocation == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Please select a delivery location.')),
        );
        return;
      }
      if (_selectedDeliveryLocation == 'Other (Type manually)' && _otherLocationController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Please type your manual location.')),
        );
        return;
      }
    }

    if (_phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Please provide a contact phone number.')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final order = await _createOrder();
      if (!context.mounted) return;
      Navigator.pop(context);

      _currentOrderId = order['orderId'].toString();
      await _startRazorpayPayment(_currentOrderId!);
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionCard(
                    theme, isDark, 
                    "Order Preference", 
                    Icons.shopping_bag_outlined,
                    [
                      Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(27),
                        ),
                        child: Row(
                          children: [
                            Expanded(child: _buildTypeToggle('Takeaway', Icons.shopping_bag_outlined)),
                            Expanded(child: _buildTypeToggle('Dine-in', Icons.restaurant_outlined)),
                            Expanded(child: _buildTypeToggle('Delivery', Icons.moped_rounded)),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  _buildSectionCard(
                    theme, isDark, 
                    "Special Instructions", 
                    Icons.note_alt_rounded,
                    [
                      TextField(
                        controller: _instructionsController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: "Any special requests? (Optional)",
                          filled: true,
                          fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  _buildSectionCard(
                    theme, isDark, 
                    "Contact Information", 
                    Icons.phone_android_rounded,
                    [
                      Text(
                        "Rider or Canteen staff may need to call you regarding your order.",
                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : Colors.black38),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          hintText: "Enter Phone Number",
                          prefixIcon: const Icon(Icons.phone_rounded, size: 20),
                          filled: true,
                          fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  if (_orderType == 'Delivery') ...[
                    _buildDeliverySection(theme, isDark),
                    const SizedBox(height: 24),
                  ],

                  _buildSectionCard(
                    theme, isDark, 
                    "Order Summary", 
                    Icons.receipt_long_rounded,
                    [
                      ...widget.items.entries
                          .where((e) => e.value > 0)
                          .map((e) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isDark ? Colors.white12 : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text('${e.value}x', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(e.key, style: const TextStyle(fontSize: 15)),
                                    ),
                                  ],
                                ),
                              )),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1),
                      ),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal',
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: Colors.grey.shade600)),
                          Text(
                            '₹${widget.totalAmount}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (_orderType != 'Dine-in' && _packagingFee > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Packaging Fee',
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(color: Colors.grey.shade600)),
                            Text(
                              '₹$_packagingFee',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ] else if (_orderType == 'Dine-in') ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Packaging Fee',
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(color: Colors.grey.shade600)),
                            Text(
                              'FREE',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (_platformFee > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Platform Fee',
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(color: Colors.grey.shade600)),
                            Text(
                              '₹$_platformFee',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (_orderType == 'Delivery' && _deliveryFee > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Delivery Fee',
                                style: theme.textTheme.bodyMedium
                                    ?.copyWith(color: Colors.grey.shade600)),
                            Text(
                              '₹$_deliveryFee',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Grand Total',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          Text(
                            '₹$_finalAmount',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: BoxDecoration(
              color: isDark ? theme.colorScheme.surface : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.security, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      'Secure Payment powered by Razorpay',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () => _handlePay(context),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Pay ₹$_finalAmount',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliverySection(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                'Delivery Address',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold, 
                  color: theme.colorScheme.primary
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            value: _selectedDeliveryLocation,
            isExpanded: true,
            hint: const Text('Select Hall or Building'),
            decoration: InputDecoration(
              filled: true,
              fillColor: isDark ? Colors.white10 : Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            items: _kgpLocations.map((loc) {
              return DropdownMenuItem(
                value: loc,
                child: Text(loc, style: const TextStyle(fontSize: 14)),
              );
            }).toList(),
            onChanged: (val) {
              setState(() {
                _selectedDeliveryLocation = val;
              });
            },
          ),

          if (_selectedDeliveryLocation == 'Other (Type manually)') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _otherLocationController,
              decoration: InputDecoration(
                hintText: 'Type your exact location...',
                filled: true,
                fillColor: isDark ? Colors.white10 : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypeToggle(String title, IconData icon) {
    final isSelected = _orderType == title;
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        setState(() {
          _orderType = title;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isSelected
              ? [BoxShadow(color: theme.colorScheme.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? theme.colorScheme.onPrimary : Colors.grey.shade600,
            ),
            const SizedBox(width: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? theme.colorScheme.onPrimary : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(ThemeData theme, bool isDark, String title, IconData icon, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                )
              ],
        border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: theme.colorScheme.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _CircleActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CircleActionBtn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.12),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

void _launchCaller(String phone) async {
  final Uri url = Uri.parse('tel:$phone');
  if (await canLaunchUrl(url)) {
    await launchUrl(url);
  }
}

void _launchWhatsApp(String phone) async {
  var cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (cleanPhone.length == 10) cleanPhone = '91$cleanPhone';
  final Uri url = Uri.parse('whatsapp://send?phone=$cleanPhone');
  try {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (e) {
    final Uri webUrl = Uri.parse('https://wa.me/$cleanPhone');
    launchUrl(webUrl, mode: LaunchMode.externalApplication);
  }
}

class PendingPaymentScreen extends StatefulWidget {
  final String orderId;
  final String canteenName;
  final String orderType;

  const PendingPaymentScreen({
    super.key,
    required this.orderId,
    required this.canteenName,
    required this.orderType,
  });

  @override
  State<PendingPaymentScreen> createState() =>
      _PendingPaymentScreenState();
}

class _PendingPaymentScreenState
    extends State<PendingPaymentScreen> {
  Timer? _pollTimer;
  String _status = 'PENDING_PAYMENT';

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  void _startPolling() {
    _pollTimer =
        Timer.periodic(const Duration(seconds: 4), (_) => _checkStatus());
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    try {
      final resp = await http
          .get(Uri.parse('$BACKEND_BASE/order/${widget.orderId}/status'));

      if (resp.statusCode == 200) {
        final j = jsonDecode(resp.body);
        final status = j['status'];

        if (!mounted) return;
        setState(() => _status = status);

        if (status == 'PAID') {
          _pollTimer?.cancel();
          _showSuccessUI(j);
        }
      }
    } catch (_) {}
  }

  void _showSuccessUI(Map<String, dynamic> orderData) {
    final theme = Theme.of(context);
    final orderType = orderData['orderType'] ?? widget.orderType;
    final isDelivery = orderType == 'Delivery';
    final rawOrderId = orderData['orderId'] ?? widget.orderId;

    String code;
    if (isDelivery) {
      code = orderData['deliveryCode'] ?? (rawOrderId.length >= 4 
          ? rawOrderId.substring(rawOrderId.length - 4).toUpperCase() 
          : rawOrderId.toUpperCase());
    } else {
      code = orderData['pickupCode'] ?? (rawOrderId.length >= 4 
          ? rawOrderId.substring(0, 4).toUpperCase() 
          : rawOrderId.toUpperCase());
    }

    final codeLabel = isDelivery ? 'Delivery Code' : 'Pickup Code';

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(30))),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: Colors.green, size: 80),
                const SizedBox(height: 16),
                const Text('Payment Successful!',
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  'Your ${orderType.toLowerCase()} order at ${widget.canteenName} is confirmed.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                       Text(codeLabel.toUpperCase(), 
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.colorScheme.primary, letterSpacing: 1.2)),
                      const SizedBox(height: 4),
                      Text(code, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 4)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Show this code to verify your order.', style: TextStyle(fontSize: 12, color: Colors.grey)),

                if (orderData['canteenPhone'] != null && orderData['canteenPhone'].toString().isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.storefront_rounded, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        const Text('Contact Canteen:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(width: 12),
                        _CircleActionBtn(
                          icon: Icons.phone_rounded,
                          color: Colors.blue,
                          onTap: () => _launchCaller(orderData['canteenPhone']),
                        ),
                        const SizedBox(width: 12),
                        _CircleActionBtn(
                          icon: Icons.chat_bubble_rounded,
                          color: const Color(0xFF25D366),
                          onTap: () => _launchWhatsApp(orderData['canteenPhone']),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.popUntil(context, (route) => route.isFirst),
                    child: const Text('Back to Home'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              const CircularProgressIndicator(strokeWidth: 6),
              const SizedBox(height: 40),
              Text('Verifying Payment...',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text('Order ID: #${widget.orderId}',
                  style: const TextStyle(color: Colors.grey)),
              const Spacer(),
              _statusStep('Payment Received',
                  _status == 'PAID' || _status == 'PENDING_PAYMENT'),
              _statusStep('Updating Backend', _status == 'PAID'),
              _statusStep('Order Confirmed', _status == 'PAID'),
              const Spacer(),
              const Text(
                'Please do not close the app or press back',
                style:
                    TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusStep(String title, bool isDone) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(isDone
              ? Icons.check_circle
              : Icons.radio_button_unchecked,
              color: isDone ? Colors.green : Colors.grey),
          const SizedBox(width: 12),
          Text(title,
              style: TextStyle(
                  color: isDone ? Colors.black : Colors.grey,
                  fontWeight:
                      isDone ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}
