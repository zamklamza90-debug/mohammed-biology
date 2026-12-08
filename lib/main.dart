import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MohammedBiologyApp());
}

class MohammedBiologyApp extends StatelessWidget {
  const MohammedBiologyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MohammedBiology',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D6E6E),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AnatomyHomeScreen(),
    );
  }
}

class AnatomyHomeScreen extends StatefulWidget {
  const AnatomyHomeScreen({super.key});

  @override
  State<AnatomyHomeScreen> createState() => _AnatomyHomeScreenState();
}

class _AnatomyHomeScreenState extends State<AnatomyHomeScreen> {
  List<dynamic> _systems = [];
  String _searchQuery = '';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAnatomyData();
  }

  Future<void> _loadAnatomyData() async {
    try {
      final rawJson = await rootBundle.loadString('assets/data/anatomy_db.json');
      final decoded = json.decode(rawJson) as Map<String, dynamic>;
      setState(() {
        _systems = (decoded['systems'] as List<dynamic>? ?? []);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'تعذر تحميل قاعدة البيانات المحلية: $e';
        _isLoading = false;
      });
    }
  }

  List> _filteredStructures() {
    final results = >[];
    final q = _searchQuery.trim().toLowerCase();

    for (final sys in _systems) {
      final systemMap = sys as Map<String, dynamic>;
      final systemName = (systemMap['name_ar'] ?? '').toString();
      final structures = (systemMap['structures'] as List<dynamic>? ?? []);

      for (final item in structures) {
        final sMap = Map<String, dynamic>.from(item as Map<String, dynamic>);
        sMap['system_name'] = systemName;

        final haystack =
            '${sMap['name_ar'] ?? ''} ${sMap['region'] ?? ''} ${sMap['description'] ?? ''} $systemName'
                .toLowerCase();

        if (q.isEmpty || haystack.contains(q)) {
          results.add(sMap);
        }
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final structures = _filteredStructures();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('MohammedBiology | التشريح البشري'),
          centerTitle: true,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_error!, textAlign: TextAlign.center),
                    ),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'ابحث عن عضو، نسيج، عظمة أو جهاز...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onChanged: (value) {
                            setState(() => _searchQuery = value);
                          },
                        ),
                      ),
                      Expanded(
                        child: structures.isEmpty
                            ? const Center(
                                child: Text('لا توجد بُنى مطابقة لبحثك حالياً.'),
                              )
                            : ListView.builder(
                                itemCount: structures.length,
                                itemBuilder: (context, index) {
                                  final item = structures[index];
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: ListTile(
                                      title: Text(
                                        item['name_ar'] ?? '',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${item['system_name']} • ${item['region'] ?? ''}',
                                      ),
                                      trailing: const Icon(
                                        Icons.view_in_ar,
                                        color: Colors.tealAccent,
                                      ),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                StructureDetailScreen(
                                              structure: item,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class StructureDetailScreen extends StatelessWidget {
  final Map<String, dynamic> structure;

  const StructureDetailScreen({super.key, required this.structure});

  @override
  Widget build(BuildContext context) {
    final modelPath = (structure['model_file'] ?? '').toString();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(structure['name_ar'] ?? 'تفاصيل البنية'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 300,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    color: Colors.black26,
                    child: modelPath.isNotEmpty
                        ? ModelViewer(
                            src: modelPath,
                            alt: structure['name_ar'] ?? '3D Anatomy Model',
                            ar: false,
                            autoRotate: true,
                            cameraControls: true,
                            backgroundColor: const Color(0xFF141E1E),
                          )
                        : const Center(
                            child: Text('لا يوجد ملف مجسم .glb مرفق بعد'),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'الجهاز: ${structure['system_name'] ?? ''}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'الموقع التشريحي: ${structure['region'] ?? ''}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text(
                structure['description'] ?? '',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
