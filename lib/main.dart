import 'dart:async';
import 'package:flutter/material.dart';
import 'billing/flutter_billing.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Billing Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ProductListPage(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page 1 – Product list (auto-connects + auto-queries on open)
// ─────────────────────────────────────────────────────────────────────────────

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  final _billing = FlutterBilling();

  List<BillingProductDetail> _products = [];
  List<PurchaseRecord> _purchases = [];
  bool _loading = true;
  String? _error;
  String? _selectedProductId;
  StreamSubscription<PurchaseUpdate>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = _billing.purchaseUpdates.listen(_onPurchaseUpdate);
    _init();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _billing.endConnection();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final connection = await _billing.connect();
      if (connection != 'connected') {
        setState(() {
          _error = 'Connection failed: $connection';
          _loading = false;
        });
        return;
      }
      final result = await _billing.queryProductDetailsAndPurchases(
        defaultBillingProducts,
      );
      setState(() {
        _products = result.productDetails;
        _purchases = result.purchaseRecords;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onPurchaseUpdate(PurchaseUpdate update) {
    if (!mounted) return;
    switch (update) {
      case PurchaseSucceeded(:final items):
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PurchaseResultPage(items: items)),
        );
      case PurchaseAlreadyOwned():
        _showError('You already own this product.');
      case PurchaseUserCanceled():
        // Nothing – user dismissed the sheet.
        break;
      case PurchasePending():
        _showError('Payment is pending. You will get access once confirmed.');
      case PurchaseError():
        _showError('Purchase failed. Please try again.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => ErrorPage(message: message)));
  }

  Future<void> _buySelected() async {
    if (_selectedProductId == null) return;
    await _billing.purchase(_selectedProductId!);
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  String _periodLabel(String? iso) {
    return switch (iso) {
      'P1W' => 'Weekly',
      'P1M' => 'Monthly',
      'P3M' => 'Quarterly',
      'P6M' => 'Half-year',
      'P1Y' => 'Yearly',
      _ => iso ?? 'One-time',
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose a plan'), centerTitle: true),
      body: _buildBody(cs),
      bottomNavigationBar: (_products.isNotEmpty && !_loading)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      onPressed: _selectedProductId != null
                          ? _buySelected
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(
                        _selectedProductId != null
                            ? 'Subscribe now'
                            : 'Select a plan',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _billing.restorePurchases,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text('Restore purchases'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildBody(ColorScheme cs) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: cs.error),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.error),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _error = null;
                  });
                  _init();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_products.isEmpty) {
      return const Center(child: Text('No products available.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: [
        // Active purchases banner
        if (_purchases.isNotEmpty) ...[
          Card(
            color: cs.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.verified, color: cs.onPrimaryContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Active: ${_purchases.map((p) => p.productId).join(', ')}',
                      style: TextStyle(color: cs.onPrimaryContainer),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Product cards
        ..._products.map((p) {
          final selected = _selectedProductId == p.productId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedProductId = p.productId),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? cs.primary : cs.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                  color: selected
                      ? cs.primaryContainer.withValues(alpha: 0.3)
                      : cs.surface,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: selected ? cs.primary : cs.outline,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name.isNotEmpty ? p.name : p.productId,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          if (p.description.isNotEmpty)
                            Text(
                              p.description,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          p.formattedPrice ?? '—',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _periodLabel(p.subscriptionPeriod),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page 2 – Purchase success result
// ─────────────────────────────────────────────────────────────────────────────

class PurchaseResultPage extends StatelessWidget {
  const PurchaseResultPage({super.key, required this.items});
  final List<PurchasedItem> items;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase complete')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.check_circle, size: 72, color: cs.primary),
          const SizedBox(height: 16),
          Text(
            'Thank you!',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Your purchase was successful.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          ...items.map((item) => _itemCard(context, item)),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _itemCard(BuildContext context, PurchasedItem item) {
    final r = item.record;
    final d = item.productDetail;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              d?.name ?? r.productId,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const Divider(height: 20),
            _row('Product ID', r.productId),
            _row('Order ID', r.orderId ?? '—'),
            _row('Price', d?.formattedPrice ?? '—'),
            _row('Period', d?.subscriptionPeriod ?? 'One-time'),
            _row('Currency', d?.priceCurrencyCode ?? '—'),
            _row('Purchase token', r.purchaseToken),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page 3 – Error page
// ─────────────────────────────────────────────────────────────────────────────

class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Oops')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 72, color: cs.error),
              const SizedBox(height: 16),
              Text(
                'Something went wrong',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Go back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
