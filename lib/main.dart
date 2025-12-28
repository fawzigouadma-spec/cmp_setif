import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('complaintsBox');
  runApp(const MyApp());
}

/// ================= MODEL =================
class Complaint {
  final String name;
  final String fixedPhone;
  final String mobilePhone;
  final String address;
  final String serviceType;
  final String complaintType;
  final String customerStatus;
  final DateTime createdAt;
  final DateTime paymentDate;

  Complaint({
    required this.name,
    required this.fixedPhone,
    required this.mobilePhone,
    required this.address,
    required this.serviceType,
    required this.complaintType,
    required this.customerStatus,
    required this.createdAt,
    required this.paymentDate,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'fixedPhone': fixedPhone,
    'mobilePhone': mobilePhone,
    'address': address,
    'serviceType': serviceType,
    'complaintType': complaintType,
    'customerStatus': customerStatus,
    'createdAt': createdAt.toIso8601String(),
    'paymentDate': paymentDate.toIso8601String(),
  };

  factory Complaint.fromMap(Map map) => Complaint(
    name: map['name'] ?? '',
    fixedPhone: map['fixedPhone'] ?? '',
    mobilePhone: map['mobilePhone'] ?? '',
    address: map['address'] ?? '',
    serviceType: map['serviceType'] ?? '',
    complaintType: map['complaintType'] ?? '',
    customerStatus: map['customerStatus'] ?? '',
    createdAt: DateTime.parse(map['createdAt']),
    paymentDate: DateTime.parse(map['paymentDate']),
  );
}

/// ================= APP =================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const HomePage(),
    );
  }
}

/// ================= HOME =================
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Box box;

  @override
  void initState() {
    super.initState();
    box = Hive.box('complaintsBox');
  }

  Future<void> exportToExcel() async {
    if (box.isEmpty) return;

    final excel = Excel.createExcel();
    final sheet = excel['الشكاوى'];

    sheet.appendRow([
      'اسم الزبون',
      'الهاتف الثابت',
      'الهاتف النقال',
      'العنوان',
      'نوع الخدمة',
      'نوع الشكوى',
      'حالة الزبون',
      'تاريخ الشكوى',
      'تاريخ تسديد المستحقات',
    ]);

    for (int i = 0; i < box.length; i++) {
      final c = Complaint.fromMap(Map.from(box.getAt(i)));
      sheet.appendRow([
        c.name,
        c.fixedPhone,
        c.mobilePhone,
        c.address,
        c.serviceType,
        c.complaintType,
        c.customerStatus,
        _formatDate(c.createdAt),
        _formatDate(c.paymentDate),
      ]);
    }

    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'اختر مكان حفظ الملف',
      fileName: 'complaints.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );

    if (path != null) {
      final fileBytes = excel.encode();
      await File(path).writeAsBytes(fileBytes!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تصدير الملف بنجاح')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CMP SETIF – شكاوى الزبائن'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: exportToExcel,
          )
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),

          // ======== الشعار ========
          Image.asset(
            'assets/images/logo_cmp_setif.png',
            height: 90,
            fit: BoxFit.contain,
          ),

          const SizedBox(height: 10),
          const Divider(),

          // ======== المحتوى ========
          Expanded(
            child: box.isEmpty
                ? const Center(child: Text('لا توجد شكاوى'))
                : ListView.builder(
              itemCount: box.length,
              itemBuilder: (context, index) {
                final c =
                Complaint.fromMap(Map.from(box.getAt(index)));
                return Card(
                  child: ListTile(
                    title: Text(c.name),
                    subtitle: Text(c.complaintType),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ComplaintDetailsPage(complaint: c),
                        ),
                      );
                    },
                    trailing: IconButton(
                      icon: const Icon(Icons.delete,
                          color: Colors.red),
                      onPressed: () {
                        box.deleteAt(index);
                        setState(() {});
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddComplaintPage()),
          );
          if (result != null) {
            box.add(result.toMap());
            setState(() {});
          }
        },
      ),
    );
  }
}

/// ================= ADD =================
class AddComplaintPage extends StatefulWidget {
  const AddComplaintPage({super.key});

  @override
  State<AddComplaintPage> createState() => _AddComplaintPageState();
}

class _AddComplaintPageState extends State<AddComplaintPage> {
  final _formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final fixedPhone = TextEditingController();
  final mobilePhone = TextEditingController();
  final address = TextEditingController();

  String serviceType = 'انترنت';
  String complaintType = 'انقطاع الخدمة';
  String customerStatus = 'جديد';
  DateTime paymentDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.red,
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo_cmp_setif.png',
              height: 50,
            ),
            const SizedBox(width: 10),
            const Text('إضافة شكوى'),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Image.asset('assets/images/logo_cmp_setif.png', height: 150),
              const SizedBox(height: 15),
              _field(name, 'اسم الزبون'),
              _field(fixedPhone, 'الهاتف الثابت'),
              _field(mobilePhone, 'الهاتف النقال'),
              _field(address, 'العنوان'),
              _dropdown('نوع الخدمة', serviceType,
                  ['انترنت', 'هاتف ثابت', '4G'],
                      (v) => setState(() => serviceType = v!)),
              _dropdown('نوع الشكوى', complaintType, [
                'انقطاع الخدمة',
                'بطء شديد',
                'تشويش الخط',
                'تأخر في التركيب',
                'تأخر في التحويل',
                'تعطل الهاتف',
                'أخرى',
              ], (v) => setState(() => complaintType = v!)),
              _dropdown('حالة الزبون', customerStatus, ['جديد', 'قديم'],
                      (v) => setState(() => customerStatus = v!)),
              const SizedBox(height: 10),
              ListTile(
                tileColor: Colors.red.shade100,
                title: const Text('تاريخ تسديد المستحقات'),
                subtitle: Text(_formatDate(paymentDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: paymentDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => paymentDate = d);
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('حفظ'),
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    Navigator.pop(
                      context,
                      Complaint(
                        name: name.text,
                        fixedPhone: fixedPhone.text,
                        mobilePhone: mobilePhone.text,
                        address: address.text,
                        serviceType: serviceType,
                        complaintType: complaintType,
                        customerStatus: customerStatus,
                        createdAt: DateTime.now(),
                        paymentDate: paymentDate,
                      ),
                    );
                  }
                },
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String l) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
        decoration: InputDecoration(
          labelText: l,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  Widget _dropdown(String l, String v, List<String> items,
      ValueChanged<String?> c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: v,
        onChanged: c,
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        decoration: InputDecoration(
          labelText: l,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

/// ================= DETAILS =================
class ComplaintDetailsPage extends StatelessWidget {
  final Complaint complaint;
  const ComplaintDetailsPage({super.key, required this.complaint});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
      AppBar(title: const Text('تفاصيل الشكوى'), backgroundColor: Colors.green),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _row('اسم الزبون', complaint.name),
              _row('الهاتف الثابت', complaint.fixedPhone),
              _row('الهاتف النقال', complaint.mobilePhone),
              _row('العنوان', complaint.address),
              _row('نوع الخدمة', complaint.serviceType),
              _row('نوع الشكوى', complaint.complaintType),
              _row('حالة الزبون', complaint.customerStatus),
              _row('تاريخ الشكوى', _formatDate(complaint.createdAt)),
              _row('تاريخ التسديد', _formatDate(complaint.paymentDate)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String l, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
              flex: 3,
              child: Text('$l:',
                  style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(flex: 5, child: Text(v)),
        ],
      ),
    );
  }
}

/// ================= UTIL =================
String _formatDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';