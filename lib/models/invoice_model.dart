class InvoiceItem {
  final String name;
  final String duration;
  final int qty;
  final int price;

  InvoiceItem({
    required this.name,
    required this.duration,
    required this.qty,
    required this.price,
  });

  int get subtotal => price * qty;

  Map<String, dynamic> toJson() => {
    'name': name,
    'duration': duration,
    'qty': qty,
    'price': price,
  };

  factory InvoiceItem.fromJson(Map<String, dynamic> json) => InvoiceItem(
    name: json['name']?.toString() ?? '',
    duration: json['duration']?.toString() ?? '1 bulan',
    qty: int.tryParse(json['qty'].toString()) ?? 1,
    price: int.tryParse(json['price'].toString()) ?? 0,
  );
}

class InvoiceModel {
  final String? id; // ID otomatis dari MockAPI
  final String orderCode;
  final String invoiceNo;
  final String customerName;
  final String whatsapp;
  final String contactType;
  final String date;
  final String paymentMethod;
  final List<InvoiceItem> items;
  final int subtotal;
  final int discount;
  final int adminFee;
  final int total;
  final String status;
  final String note;

  InvoiceModel({
    this.id,
    required this.orderCode,
    required this.invoiceNo,
    required this.customerName,
    required this.whatsapp,
    this.contactType = 'WhatsApp',
    required this.date,
    required this.paymentMethod,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.adminFee,
    required this.total,
    required this.status,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
    'orderCode': orderCode,
    'invoiceNo': invoiceNo,
    'customerName': customerName,
    'whatsapp': whatsapp,
    'contactType': contactType,
    'date': date,
    'paymentMethod': paymentMethod,
    'items': items.map((e) => e.toJson()).toList(),
    'subtotal': subtotal,
    'discount': discount,
    'adminFee': adminFee,
    'total': total,
    'status': 'Lunas',
    'note': note,
  };

  factory InvoiceModel.fromJson(Map<String, dynamic> json) => InvoiceModel(
    id: json['id']?.toString(),
    orderCode: json['orderCode']?.toString() ?? 'ORD-001',
    invoiceNo: json['invoiceNo']?.toString() ?? 'INV-00128',
    customerName: json['customerName']?.toString() ?? 'Pelanggan',
    whatsapp: json['whatsapp']?.toString() ?? '',
    contactType: json['contactType']?.toString() ?? 'WhatsApp',
    date: json['date']?.toString() ?? '',
    paymentMethod: json['paymentMethod']?.toString() ?? 'QRIS',
    items: (json['items'] as List? ?? [])
        .map((e) => InvoiceItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    subtotal: int.tryParse(json['subtotal'].toString()) ?? 0,
    discount: int.tryParse(json['discount'].toString()) ?? 0,
    adminFee: int.tryParse(json['adminFee'].toString()) ?? 0,
    total: int.tryParse(json['total'].toString()) ?? 0,
    status: 'Lunas',
    note: json['note']?.toString() ?? '',
  );
}

class DraftModel {
  final String id;
  final String customerName;
  final String whatsapp;
  final String contactType;
  final String date;
  final String paymentMethod;
  final List<dynamic> rows;
  final int discount;
  final int adminFee;
  final String status;
  final String note;
  final int totalEstimate;

  DraftModel({
    required this.id,
    required this.customerName,
    required this.whatsapp,
    this.contactType = 'WhatsApp',
    required this.date,
    required this.paymentMethod,
    required this.rows,
    required this.discount,
    required this.adminFee,
    required this.status,
    required this.note,
    required this.totalEstimate,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'customerName': customerName,
    'whatsapp': whatsapp,
    'contactType': contactType,
    'date': date,
    'paymentMethod': paymentMethod,
    'rows': rows,
    'discount': discount,
    'adminFee': adminFee,
    'status': status,
    'note': note,
    'totalEstimate': totalEstimate,
  };

  factory DraftModel.fromJson(Map<String, dynamic> json) => DraftModel(
    id: json['id']?.toString() ?? '',
    customerName: json['customerName']?.toString() ?? '',
    whatsapp: json['whatsapp']?.toString() ?? '',
    contactType: json['contactType']?.toString() ?? 'WhatsApp',
    date: json['date']?.toString() ?? '',
    paymentMethod: json['paymentMethod']?.toString() ?? 'QRIS All Payment',
    rows: List<dynamic>.from(json['rows'] ?? []),
    discount: int.tryParse(json['discount'].toString()) ?? 0,
    adminFee: int.tryParse(json['adminFee'].toString()) ?? 0,
    status: json['status']?.toString() ?? 'Lunas',
    note: json['note']?.toString() ?? '',
    totalEstimate: int.tryParse(json['totalEstimate'].toString()) ?? 0,
  );
}
