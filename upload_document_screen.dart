import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sfpdf;

import '../shared.dart';
import 'audio_player_screen.dart';
import 'home_features.dart';
import 'notification_screens.dart';

class UploadedFile {
  final String name;
  final int bytes;
  Uint8List? data;
  final String mimeType;
  String? storagePath;
  bool selected;

  UploadedFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
    this.data,
    this.storagePath,
    this.selected = false,
  });

  String get ext =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  bool get isImage => ['jpg', 'jpeg', 'png', 'webp'].contains(ext);

  bool get isUploaded => storagePath != null;
}

class UploadDocumentScreen extends StatefulWidget {
  const UploadDocumentScreen({super.key});

  @override
  State<UploadDocumentScreen> createState() => _UploadDocumentScreenState();
}

class _UploadDocumentScreenState extends State<UploadDocumentScreen> {
  static const int maxBytes = 25 * 1024 * 1024;
  static const int maxChars = 3900;

  static const Map<String, List<String>> extensions = {
    'PDF': ['pdf'],
    'DOCX': ['docx'],
    'TXT': ['txt'],
    'IMAGE': ['jpg', 'jpeg', 'png', 'webp'],
  };

  final supabase = Supabase.instance.client;
  final Set<String> _filter = {};
  final List<UploadedFile> _recent = [];

  bool _busy = false;
  bool _loading = true;

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        _snack('Please login first');
        return;
      }

      final result = await supabase
          .from('document_uploads')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        _recent.clear();
        for (final row in result) {
          _recent.add(
            UploadedFile(
              name: row['file_name'] as String,
              bytes: (row['file_size'] as num).toInt(),
              mimeType: row['mime_type'] as String,
              storagePath: row['storage_path'] as String,
            ),
          );
        }
      });
    } catch (e) {
      _snack('Could not load uploads: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _mimeType(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'txt':
        return 'text/plain';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _browse() async {
    final allowed = _filter.isEmpty
        ? extensions.values.expand((e) => e).toList()
        : _filter.expand((e) => extensions[e]!).toList();

    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: allowed,
      );

      if (picked == null) return;

      final ext = picked.name.split('.').last.toLowerCase();

      if (!extensions.values.any((list) => list.contains(ext))) {
        _snack('Unsupported file type');
        return;
      }

      final bytes = await picked.readAsBytes();

      if (bytes.length > maxBytes) {
        _snack('File is larger than 25MB');
        return;
      }

      final file = UploadedFile(
        name: picked.name,
        bytes: bytes.length,
        data: bytes,
        mimeType: _mimeType(ext),
        selected: true,
      );

      if (!mounted) return;

      setState(() {
        for (final item in _recent) {
          item.selected = false;
        }
        _recent.insert(0, file);
      });
    } catch (e) {
      _snack('File selection failed: $e');
    }
  }

  Future<void> _uploadSelected() async {
    final selected = _recent.where((file) => file.selected).toList();

    if (selected.isEmpty) {
      _snack('Please select a file first');
      return;
    }

    final file = selected.first;

    if (file.isUploaded) {
      _snack('This file is already uploaded');
      return;
    }

    final user = supabase.auth.currentUser;

    if (user == null) {
      _snack('Please login before uploading');
      return;
    }

    if (file.data == null) {
      _snack('File data is missing. Select the file again.');
      return;
    }

    setState(() => _busy = true);

    try {
      final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final storagePath =
          '${user.id}/${DateTime.now().microsecondsSinceEpoch}_$safeName';

      // Upload file to Supabase Storage
      await supabase.storage.from('user_uploads').uploadBinary(
        storagePath,
        file.data!,
        fileOptions: FileOptions(contentType: file.mimeType, upsert: false),
      );

      try {
        // Save file details in Supabase Database
        await supabase.from('document_uploads').insert({
          'user_id': user.id,
          'file_name': file.name,
          'storage_path': storagePath,
          'file_size': file.bytes,
          'mime_type': file.mimeType,
        });
      } catch (e) {
        // Remove Storage file if database insert fails
        await supabase.storage.from('user_uploads').remove([storagePath]);
        rethrow;
      }

      if (!mounted) return;

      setState(() => file.storagePath = storagePath);

      _snack('File uploaded successfully to Supabase!');
      await addNotification('${file.name} uploaded successfully');
      await _loadRecent();
    } on StorageException catch (e) {
      _snack('Storage error: ${e.message}');
    } catch (e) {
      _snack('Upload failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List?> _getFileBytes(UploadedFile file) async {
    if (file.data != null) return file.data;
    if (file.storagePath == null) return null;

    return await supabase.storage
        .from('user_uploads')
        .download(file.storagePath!);
  }

  String _extract(UploadedFile file, Uint8List data) {
    try {
      switch (file.ext) {
        case 'txt':
          return utf8.decode(data, allowMalformed: true);

        case 'pdf':
          final doc = sfpdf.PdfDocument(inputBytes: data);
          final text = sfpdf.PdfTextExtractor(doc).extractText();
          doc.dispose();
          return text;

        case 'docx':
          final archive = ZipDecoder().decodeBytes(data);

          for (final item in archive) {
            if (item.name == 'word/document.xml') {
              final xml = utf8.decode(
                item.content as List<int>,
                allowMalformed: true,
              );

              return xml
                  .replaceAll('</w:p>', '\n')
                  .replaceAll(RegExp(r'<[^>]+>'), '')
                  .replaceAll('&lt;', '<')
                  .replaceAll('&gt;', '>')
                  .replaceAll('&quot;', '"')
                  .replaceAll('&apos;', "'")
                  .replaceAll('&amp;', '&');
            }
          }

          return '';

        default:
          return '';
      }
    } catch (_) {
      return '';
    }
  }

  Future<void> _continue() async {
    final selected = _recent.where((file) => file.selected).toList();

    if (selected.isEmpty) {
      _snack('Please select a file first');
      return;
    }

    final file = selected.first;

    if (file.isImage) {
      _snack(
        'Images are uploaded, but image text reading is not available yet.',
      );
      return;
    }

    setState(() => _busy = true);

    try {
      final bytes = await _getFileBytes(file);

      if (bytes == null) {
        _snack('Could not load file');
        return;
      }

      String text = _extract(file, bytes)
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();

      if (text.isEmpty) {
        _snack('No readable text found in this file');
        return;
      }

      if (text.length > maxChars) {
        text = text.substring(0, maxChars);
        _snack('Only first $maxChars characters will be read');
      }

      // Home screen ki Recent Readings mein save karein
      await addRecentReading(file.name, text);

      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AudioPlayerScreen(title: file.name, text: text),
        ),
      );
    } catch (e) {
      _snack('Could not process file: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _size(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  IconData _iconFor(String ext) {
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'docx':
        return Icons.article_outlined;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'webp':
        return Icons.image_outlined;
      default:
        return Icons.description_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: kInk),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Expanded(
                    child: Text(
                      'Upload Document',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: kInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            const SizedBox(height: 24),
            GlassCard(
              radius: 20,
              tint: const Color(0xFFE4E5FF),
              onTap: _browse,
              padding: EdgeInsets.zero,
              child: Container(
                height: 200,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF6C6CF0),
                    width: 1.4,
                  ),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_upload_outlined,
                      size: 46,
                      color: Color(0xFF5A4FCF),
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Browse files to upload',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: kInk,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'PDF, DOCX, TXT, JPG, PNG, WEBP (25MB)',
                      style: TextStyle(fontSize: 10, color: kMuted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: extensions.keys.map((type) {
                return FilterChip(
                  label: Text(type),
                  selected: _filter.contains(type),
                  onSelected: (value) {
                    setState(() {
                      if (value) {
                        _filter.add(type);
                      } else {
                        _filter.remove(type);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Uploads',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: kInk,
                  ),
                ),
                IconButton(
                  onPressed: _loadRecent,
                  icon: const Icon(Icons.refresh, color: kIndigo),
                ),
              ],
            ),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_recent.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No files uploaded yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: kMuted),
                ),
              ),
            for (final file in _recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 14,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(_iconFor(file.ext), size: 30, color: kInk),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              file.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: kInk,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${_size(file.bytes)} • ${file.isUploaded ? 'Uploaded to Supabase' : 'Not uploaded'}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: kMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Checkbox(
                        value: file.selected,
                        activeColor: kIndigo,
                        onChanged: (value) {
                          setState(() {
                            for (final item in _recent) {
                              item.selected = false;
                            }
                            file.selected = value ?? false;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            if (_busy)
              const Center(child: CircularProgressIndicator())
            else ...[
              GlassButton(
                label: 'Upload to Supabase',
                onPressed: _uploadSelected,
                filled: true,
              ),
              const SizedBox(height: 12),
              GlassButton(
                label: 'Continue to Voice Reader',
                onPressed: _continue,
                filled: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}