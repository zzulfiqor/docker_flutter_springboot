import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String _baseUrl =
    String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8080');

void main() {
  runApp(const ProductApp());
}

class ProductApp extends StatelessWidget {
  const ProductApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Product CRUD',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const ProductListPage(),
    );
  }
}

// ─── Model ───────────────────────────────────────────────────────────────────

class Product {
  final int? id;
  final String name;
  final double price;
  final int stock;

  const Product({this.id, required this.name, required this.price, required this.stock});

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as int?,
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        stock: j['stock'] as int,
      );

  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'stock': stock};
}

// ─── API ─────────────────────────────────────────────────────────────────────

class ProductApi {
  static const _headers = {'Content-Type': 'application/json'};

  static Future<List<Product>> fetchAll() async {
    final res = await http.get(Uri.parse('$_baseUrl/api/products'));
    _checkStatus(res);
    return (jsonDecode(res.body) as List).map((e) => Product.fromJson(e)).toList();
  }

  static Future<Product> fetchOne(int id) async {
    final res = await http.get(Uri.parse('$_baseUrl/api/products/$id'));
    _checkStatus(res);
    return Product.fromJson(jsonDecode(res.body));
  }

  static Future<Product> create(Product p) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/api/products'),
      headers: _headers,
      body: jsonEncode(p.toJson()),
    );
    _checkStatus(res, expectedStatus: 201);
    return Product.fromJson(jsonDecode(res.body));
  }

  static Future<Product> update(int id, Product p) async {
    final res = await http.put(
      Uri.parse('$_baseUrl/api/products/$id'),
      headers: _headers,
      body: jsonEncode(p.toJson()),
    );
    _checkStatus(res);
    return Product.fromJson(jsonDecode(res.body));
  }

  static Future<void> delete(int id) async {
    final res = await http.delete(Uri.parse('$_baseUrl/api/products/$id'));
    _checkStatus(res, expectedStatus: 204);
  }

  static void _checkStatus(http.Response res, {int expectedStatus = 200}) {
    if (res.statusCode != expectedStatus) {
      throw HttpException('HTTP ${res.statusCode}: ${res.body}');
    }
  }
}

class HttpException implements Exception {
  final String message;
  HttpException(this.message);
  @override
  String toString() => message;
}

// ─── List Page ───────────────────────────────────────────────────────────────

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  List<Product> _products = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _loading = true);
    try {
      final list = await ProductApi.fetchAll();
      setState(() => _products = list);
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _openForm({Product? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => ProductFormDialog(existing: existing),
    );
    if (saved == true) _loadProducts();
  }

  Future<void> _confirmDelete(Product p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${p.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _loading = true);
    try {
      await ProductApi.delete(p.id!);
      _loadProducts();
    } catch (e) {
      _showError(e.toString());
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? const Center(child: Text('No products. Add one!'))
              : SingleChildScrollView(
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('ID')),
                      DataColumn(label: Text('Name')),
                      DataColumn(label: Text('Price')),
                      DataColumn(label: Text('Stock')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rows: _products
                        .map((p) => DataRow(cells: [
                              DataCell(Text('${p.id}')),
                              DataCell(Text(p.name)),
                              DataCell(Text(p.price.toStringAsFixed(2))),
                              DataCell(Text('${p.stock}')),
                              DataCell(Row(children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: _loading ? null : () => _openForm(existing: p),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: _loading ? null : () => _confirmDelete(p),
                                ),
                              ])),
                            ]))
                        .toList(),
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loading ? null : () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// ─── Form Dialog ─────────────────────────────────────────────────────────────

class ProductFormDialog extends StatefulWidget {
  final Product? existing;
  const ProductFormDialog({super.key, this.existing});

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _price = TextEditingController(text: widget.existing?.price.toStringAsFixed(2) ?? '');
    _stock = TextEditingController(text: widget.existing?.stock.toString() ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final p = Product(
      name: _name.text.trim(),
      price: double.parse(_price.text),
      stock: int.parse(_stock.text),
    );
    try {
      if (widget.existing == null) {
        await ProductApi.create(p);
      } else {
        await ProductApi.update(widget.existing!.id!, p);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Product' : 'Add Product'),
      content: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          TextFormField(
            controller: _price,
            decoration: const InputDecoration(labelText: 'Price'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              final n = double.tryParse(v ?? '');
              if (n == null || n < 0) return 'Enter a valid price >= 0';
              return null;
            },
          ),
          TextFormField(
            controller: _stock,
            decoration: const InputDecoration(labelText: 'Stock'),
            keyboardType: TextInputType.number,
            validator: (v) {
              final n = int.tryParse(v ?? '');
              if (n == null || n < 0) return 'Enter a valid stock >= 0';
              return null;
            },
          ),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(isEdit ? 'Update' : 'Add'),
        ),
      ],
    );
  }
}
