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
      ),
      home: const BillingDemoPage(),
    );
  }
}

class BillingDemoPage extends StatefulWidget {
  const BillingDemoPage({super.key});

  @override
  State<BillingDemoPage> createState() => _BillingDemoPageState();
}

class _BillingDemoPageState extends State<BillingDemoPage> {
  final _billing = FlutterBilling();

  String _status = 'Not connected';
  List<BillingProductDetail> _products = [];
  List<PurchaseRecord> _purchases = [];
  String? _lastEvent;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _billing.purchaseUpdates.listen(_onPurchaseUpdate);
  }

  @override
  void dispose() {
    _billing.endConnection();
    super.dispose();
  }

  void _onPurchaseUpdate(PurchaseUpdate update) {
    setState(() {
      _lastEvent = switch (update) {
        PurchaseSucceeded(:final items) =>
          'Succeeded: ${items.map((i) => i.record.productId).join(', ')}',
        PurchaseAlreadyOwned() => 'Already owned',
        PurchaseUserCanceled() => 'User canceled',
        PurchasePending() => 'Pending payment',
        PurchaseError() => 'Error occurred',
      };
    });
  }

  Future<void> _connect() async {
    setState(() => _loading = true);
    final result = await _billing.connect();
    setState(() {
      _status = 'Connection: $result';
      _loading = false;
    });
  }

  Future<void> _query() async {
    setState(() => _loading = true);
    final result =
        await _billing.queryProductDetailsAndPurchases(defaultBillingProducts);
    setState(() {
      _products = result.productDetails;
      _purchases = result.purchaseRecords;
      _loading = false;
    });
  }

  Future<void> _purchase(String productId) async {
    setState(() => _lastEvent = 'Launching purchase for $productId...');
    await _billing.purchase(productId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Billing Demo'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(_status, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(children: [
                  ElevatedButton(
                      onPressed: _connect, child: const Text('Connect')),
                  const SizedBox(width: 8),
                  ElevatedButton(
                      onPressed: _query, child: const Text('Query Products')),
                ]),
                if (_lastEvent != null) ...[
                  const Divider(),
                  Text('Last event: $_lastEvent',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.primary)),
                ],
                if (_purchases.isNotEmpty) ...[
                  const Divider(),
                  Text('Active purchases',
                      style: Theme.of(context).textTheme.titleSmall),
                  ..._purchases.map((r) => ListTile(
                        dense: true,
                        title: Text(r.productId),
                        subtitle: Text('orderId: ${r.orderId ?? '-'}'),
                        trailing: Icon(
                          r.isPurchased ? Icons.check_circle : Icons.schedule,
                          color: r.isPurchased ? Colors.green : Colors.orange,
                        ),
                      )),
                ],
                if (_products.isNotEmpty) ...[
                  const Divider(),
                  Text('Available products',
                      style: Theme.of(context).textTheme.titleSmall),
                  ..._products.map((p) => Card(
                        child: ListTile(
                          title:
                              Text(p.name.isEmpty ? p.productId : p.name),
                          subtitle: Text(
                              '${p.formattedPrice ?? '-'}  •  ${p.subscriptionPeriod ?? 'one-time'}'),
                          trailing: ElevatedButton(
                            onPressed: () => _purchase(p.productId),
                            child: const Text('Buy'),
                          ),
                        ),
                      )),
                ],
                const Divider(),
                OutlinedButton(
                  onPressed: _billing.restorePurchases,
                  child: const Text('Restore purchases (iOS)'),
                ),
              ],
            ),
    );
  }
}
