// lib/features/fs/file_manager_page.dart
import 'dart:html' as html;

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../auth/auth_provider.dart';
import 'fs_models.dart';
import 'fs_provider.dart';

class FileManagerPage extends StatefulWidget {
  const FileManagerPage({super.key});

  @override
  State<FileManagerPage> createState() => _FileManagerPageState();
}

class _FileManagerPageState extends State<FileManagerPage> {
  // seleção básica (futuro: multi-select/ações em lote)
  final Set<String> _selectedNames = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context.read<FsProvider>().load('/');
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final fs = context.watch<FsProvider>();
    final fsProvider = context.read<FsProvider>();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF101922)
          : const Color(0xFFF6F7F8),
      body: Column(
        children: [
          _buildHeader(context, auth),
          Expanded(
            child: SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTitleBar(context, fs),
                        const SizedBox(height: 8),
                        _buildBreadcrumb(context, fsProvider, fs),
                        const SizedBox(height: 12),
                        _buildTableContainer(context, fs, fsProvider),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // HEADER (topo fixo)
  Widget _buildHeader(BuildContext context, AuthProvider auth) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF101922) : const Color(0xFFF6F7F8),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withOpacity(isDark ? 0.08 : 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          // Logo + título
          Row(
            children: [
              const Icon(
                Icons.folder_copy_rounded,
                color: Color(0xFF1173D4),
                size: 30,
              ),
              const SizedBox(width: 8),
              Text(
                'File Manager',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Search
          SizedBox(
            width: 260,
            child: TextField(
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 10,
                ),
                hintText: 'Search',
                hintStyle: TextStyle(
                  color: (isDark ? Colors.white : Colors.black87).withOpacity(
                    0.5,
                  ),
                  fontSize: 13,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  size: 18,
                  color: (isDark ? Colors.white : Colors.black87).withOpacity(
                    0.6,
                  ),
                ),
                filled: true,
                fillColor: isDark
                    ? Colors.white.withOpacity(0.06)
                    : Colors.white,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFF1173D4),
                    width: 1.2,
                  ),
                ),
              ),
              onChanged: (value) {
                // TODO: integrar com /fs/search (debounce)
              },
            ),
          ),
          const SizedBox(width: 12),
          // Settings
          // _iconButton(
          //   icon: Icons.settings_outlined,
          //   tooltip: 'Configurações',
          //   onTap: () {
          //     // TODO: abrir modal de preferências (tema, idioma, etc.)
          //   },
          // ),
          const SizedBox(width: 8),
          // Avatar + menu logout
          GestureDetector(
            onTapDown: (d) async {
              final overlay =
                  Overlay.of(context).context.findRenderObject() as RenderBox;
              final position = RelativeRect.fromRect(
                Rect.fromLTWH(d.globalPosition.dx, d.globalPosition.dy, 40, 40),
                Offset.zero & overlay.size,
              );

              final value = await showMenu<String>(
                context: context, 
                position: position,
                items: <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    enabled: false, // apenas informativo
                    child: Text(
                      auth.user != null
                          ? '${auth.user!.name}\n${auth.user!.email}'
                          : 'Usuário',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'logout',
                    child: Text('Sair'),
                  ),
                ],
              );

              if (value == 'logout') {
                context.read<AuthProvider>().logout();
              }
            },
            child: CircleAvatar(
              radius: 18,
              // backgroundColor: Colors.white.withOpacity(0.15),
              child: Text(
                _initials(auth),
                style: const TextStyle(fontSize: 13, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Colors.white.withOpacity(0.05),
          ),
          child: Icon(icon, size: 20, color: Colors.white.withOpacity(0.8)),
        ),
      ),
    );
  }

  // TÍTULO + BOTÕES
  Widget _buildTitleBar(BuildContext context, FsProvider fs) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentLabel = _currentFolderLabel(fs.currentPath);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              currentLabel,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage your files and folders on the VPS.',
              style: TextStyle(
                fontSize: 13,
                color: (isDark ? Colors.white : Colors.black87).withOpacity(
                  0.6,
                ),
              ),
            ),
          ],
        ),
        Row(
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                backgroundColor: Colors.white.withOpacity(isDark ? 0.06 : 0.9),
                foregroundColor: isDark ? Colors.white : Colors.black87,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => _handleUpload(context),
              icon: const Icon(Icons.upload_file, size: 18),
              label: const Text('Upload', style: TextStyle(fontSize: 13)),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                backgroundColor: const Color(0xFF1173D4),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              onPressed: () async {
                final name = await _prompt(context, 'Nome da nova pasta');
                if (name != null && name.trim().isNotEmpty) {
                  await context.read<FsProvider>().createFolder(name.trim());
                }
              },
              icon: const Icon(Icons.create_new_folder, size: 18),
              label: const Text('New Folder', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ],
    );
  }

  // BREADCRUMB
  Widget _buildBreadcrumb(
    BuildContext context,
    FsProvider fsProvider,
    FsProvider fs,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final parts = fs.currentPath.split('/').where((e) => e.isNotEmpty).toList();

    return Row(
      children: [
        Icon(
          Icons.home_filled,
          size: 18,
          color: (isDark ? Colors.white : Colors.black87).withOpacity(0.7),
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: () => fsProvider.load('/'),
          child: Text(
            'root',
            style: TextStyle(
              fontSize: 12,
              color: (isDark ? Colors.white : Colors.black87).withOpacity(0.7),
            ),
          ),
        ),
        for (int i = 0; i < parts.length; i++) ...[
          const SizedBox(width: 4),
          Text(
            '/',
            style: TextStyle(
              fontSize: 12,
              color: (isDark ? Colors.white : Colors.black87).withOpacity(0.5),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () {
              final sub = '/' + parts.take(i + 1).join('/');
              fsProvider.load(sub);
            },
            child: Text(
              parts[i],
              style: TextStyle(
                fontSize: 12,
                color: (isDark ? Colors.white : Colors.black87).withOpacity(
                  0.8,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // TABELA
  Widget _buildTableContainer(
    BuildContext context,
    FsProvider fs,
    FsProvider fsProvider,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (fs.loading) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(24),
        decoration: _tableDecoration(isDark),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (fs.items.isEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(24),
        decoration: _tableDecoration(isDark),
        child: Text(
          'Nenhum arquivo ou pasta aqui ainda.',
          style: TextStyle(
            fontSize: 13,
            color: (isDark ? Colors.white : Colors.black87).withOpacity(0.7),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: _tableDecoration(isDark),
      child: Column(
        children: [
          // Cabeçalho
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.white.withOpacity(0.08)),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Checkbox(
                    value:
                        _selectedNames.length == fs.items.length &&
                        fs.items.isNotEmpty,
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selectedNames
                            ..clear()
                            ..addAll(fs.items.map((e) => e.name));
                        } else {
                          _selectedNames.clear();
                        }
                      });
                    },
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const SizedBox(width: 16),
                _headerCell('Name'),
                _headerCell('Size'),
                _headerCell('Last Modified'),
                const Spacer(),
                const SizedBox(width: 40), // espaço p/ ações
              ],
            ),
          ),
          // Linhas
          ...fs.items.map(
            (item) => _buildRow(
              context: context,
              item: item,
              fs: fs,
              fsProvider: fsProvider,
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _tableDecoration(bool isDark) {
    return BoxDecoration(
      color: isDark ? Colors.white.withOpacity(0.04) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withOpacity(isDark ? 0.08 : 0.2)),
    );
  }

  Widget _headerCell(String label) {
    return SizedBox(
      width: 160,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Colors.white.withOpacity(0.6),
        ),
      ),
    );
  }

  Widget _buildRow({
    required BuildContext context,
    required FsItem item,
    required FsProvider fs,
    required FsProvider fsProvider,
    required bool isDark,
  }) {
    final fullPath = _joinPath(fs.currentPath, item.name);
    final selected = _selectedNames.contains(item.name);

    return InkWell(
      onTap: () async {
        if (item.type == FsItemType.folder) {
          fsProvider.load(fullPath);
        } else {
          await _previewFile(context, fs, item);
        }
      },
      hoverColor: Colors.white.withOpacity(isDark ? 0.04 : 0.04),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Checkbox(
                value: selected,
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _selectedNames.add(item.name);
                    } else {
                      _selectedNames.remove(item.name);
                    }
                  });
                },
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 16),
            // Nome + ícone
            SizedBox(
              width: 220,
              child: Row(
                children: [
                  Icon(
                    item.type == FsItemType.folder
                        ? Icons.folder
                        : Icons.insert_drive_file,
                    size: 20,
                    color: const Color(0xFF1173D4),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      item.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Tamanho
            SizedBox(
              width: 120,
              child: Text(
                item.type == FsItemType.folder ? '--' : _formatSize(item.size),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(isDark ? 0.6 : 0.7),
                ),
              ),
            ),
            // Data modificação
            SizedBox(
              width: 160,
              child: Text(
                item.modifiedAt != null
                    ? item.modifiedAt!.toIso8601String().split('T').first
                    : '--',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(isDark ? 0.6 : 0.7),
                ),
              ),
            ),
            const Spacer(),
            // Ações
            // Ações
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.type == FsItemType.file) ...[
                  IconButton(
                    tooltip: 'Visualizar',
                    icon: Icon(Icons.visibility_outlined, size: 18),
                    onPressed: () async => _previewFile(context, fs, item),
                  ),
                  IconButton(
                    tooltip: 'Download',
                    icon: Icon(Icons.download_outlined, size: 18),
                    onPressed: () async => _downloadFile(context, fs, item),
                  ),
                ],
                IconButton(
                  tooltip: 'Renomear',
                  icon: Icon(Icons.edit_outlined, size: 18),
                  onPressed: () async {
                    final newName = await _prompt(
                      context,
                      'Renomear "${item.name}" para:',
                      initialValue: item.name,
                    );
                    if (newName != null &&
                        newName.trim().isNotEmpty &&
                        newName.trim() != item.name) {
                      await fsProvider.renameItem(item, newName.trim());
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Mover para outra pasta',
                  icon: Icon(Icons.drive_file_move_outlined, size: 18),
                  onPressed: () async {
                    final dest = await _selectDestinationPath(
                      context,
                      currentPath: fs.currentPath,
                    );
                    if (dest != null && dest.trim().isNotEmpty) {
                      await fsProvider.moveItem(item, dest.trim());
                    }
                  },
                ),
                IconButton(
                  tooltip: 'Excluir',
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: Colors.redAccent.withOpacity(0.9),
                  ),
                  onPressed: () async {
                    final ok = await _confirm(
                      context,
                      'Excluir "${item.name}"?',
                    );
                    if (ok == true) {
                      await fsProvider.deleteItem(item);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // HELPERS UI / FORMATO / DIALOGS

  String _currentFolderLabel(String path) {
    if (path == '/' || path.isEmpty) return 'Home';
    final parts = path.split('/').where((e) => e.isNotEmpty).toList();
    return parts.isNotEmpty ? parts.last : 'Home';
  }

  String _initials(AuthProvider auth) {
    final name = auth.user?.name ?? 'U';
    final parts = name.trim().split(' ');
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  String _formatSize(int? size) {
    if (size == null || size <= 0) return '--';
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;
    if (size >= gb) {
      return '${(size / gb).toStringAsFixed(2)} GB';
    } else if (size >= mb) {
      return '${(size / mb).toStringAsFixed(2)} MB';
    } else if (size >= kb) {
      return '${(size / kb).toStringAsFixed(2)} KB';
    }
    return '$size B';
  }

  String _joinPath(String base, String name) {
    if (base == '/' || base.isEmpty) return '/$name';
    return '$base/$name';
  }

  Future<String?> _prompt(
    BuildContext context,
    String title, {
    String initialValue = '',
  }) async {
    final controller = TextEditingController(text: initialValue);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Digite aqui'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<String?> _selectDestinationPath(
    BuildContext context, {
    required String currentPath,
  }) async {
    final controller = TextEditingController(text: currentPath);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Mover para pasta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informe o caminho da pasta de destino (ex: /, /projetos, /docs/2024).',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              decoration: const InputDecoration(hintText: '/destino'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Mover'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirm(BuildContext context, String message) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmação'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Não'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sim'),
          ),
        ],
      ),
    );
  }

  // UPLOAD / DOWNLOAD / PREVIEW

  Future<void> _handleUpload(BuildContext context) async {
    final fs = context.read<FsProvider>();
    try {
      final result = await FilePicker.platform.pickFiles(
        withData: true, // web-friendly
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.bytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível ler o arquivo selecionado.'),
          ),
        );
        return;
      }

      final api = ApiClient();
      final formData = FormData.fromMap({
        'pathParent': fs.currentPath,
        'file': MultipartFile.fromBytes(file.bytes!, filename: file.name),
      });

      await api.dio.post('/fs/upload', data: formData);

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Upload concluído')));
      await context.read<FsProvider>().load(fs.currentPath);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Falha no upload')));
    }
  }

  Future<void> _downloadFile(
    BuildContext context,
    FsProvider fs,
    FsItem item,
  ) async {
    final api = ApiClient();
    final path = _joinPath(fs.currentPath, item.name);

    try {
      final res = await api.dio.get<List<int>>(
        '/fs/download',
        queryParameters: {'path': path},
        options: Options(responseType: ResponseType.bytes),
      );

      final bytes = res.data;
      if (bytes == null) throw Exception('Sem conteúdo');

      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);

      final anchor = html.AnchorElement(href: url)
        ..download = item.name
        ..click();

      html.Url.revokeObjectUrl(url);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Falha ao fazer download')));
    }
  }

  Future<void> _previewFile(
    BuildContext context,
    FsProvider fs,
    FsItem item,
  ) async {
    final lower = item.name.toLowerCase();
    final isImage =
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp');
    final isPdf = lower.endsWith('.pdf');

    if (!isImage && !isPdf) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Preview disponível apenas para imagens e PDF no momento.',
          ),
        ),
      );
      return;
    }

    final api = ApiClient();
    final path = _joinPath(fs.currentPath, item.name);

    try {
      final res = await api.dio.get<List<int>>(
        '/fs/download',
        // ideal: criar /fs/preview com Content-Disposition inline
        queryParameters: {'path': path},
        options: Options(responseType: ResponseType.bytes),
      );

      final bytes = res.data;
      if (bytes == null) throw Exception('Sem conteúdo');

      final blob = html.Blob([bytes], isPdf ? 'application/pdf' : 'image/jpeg');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.window.open(url, '_blank');

      Future.delayed(const Duration(seconds: 10), () {
        html.Url.revokeObjectUrl(url);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falha ao carregar preview')),
      );
    }
  }
}
