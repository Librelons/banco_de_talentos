import 'package:flutter/material.dart';
import '../config.dart';

String workPhotoUrl(String path) => supa.storage.from(workBucket).getPublicUrl(path);

/// Grade de fotos de trabalhos de um profissional (somente leitura).
/// Só carrega quando a tela do perfil é aberta, para não pesar na busca.
class WorkGallery extends StatefulWidget {
  final String profileId;
  const WorkGallery({super.key, required this.profileId});
  @override
  State<WorkGallery> createState() => _WorkGalleryState();
}

class _WorkGalleryState extends State<WorkGallery> {
  List<String> _urls = [];
  bool _loading = true, _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await supa
          .from('work_photos')
          .select('path')
          .eq('profile_id', widget.profileId)
          .order('created_at');
      if (!mounted) return;
      setState(() {
        _urls = List<Map<String, dynamic>>.from(data)
            .map((r) => workPhotoUrl(r['path'] as String))
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _failed = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
    }
    if (_failed) return const Text('Não foi possível carregar as fotos.');
    if (_urls.isEmpty) return const Text('Ainda sem fotos de trabalhos.');

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _urls.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
      itemBuilder: (context, i) => Semantics(
        button: true,
        label: 'Foto de trabalho ${i + 1} de ${_urls.length}. Toque para ampliar.',
        child: InkWell(
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => _PhotoViewer(urls: _urls, start: i))),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: PhotoThumb(url: _urls[i]),
          ),
        ),
      ),
    );
  }
}

/// Imagem da rede com indicador de carregando e ícone se falhar.
class PhotoThumb extends StatelessWidget {
  final String url;
  final BoxFit fit;
  const PhotoThumb({super.key, required this.url, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (c, child, p) => p == null
          ? child
          : Container(color: bg, child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
      errorBuilder: (c, e, s) =>
          Container(color: bg, child: const Center(child: Icon(Icons.broken_image_outlined))),
    );
  }
}

class _PhotoViewer extends StatefulWidget {
  final List<String> urls;
  final int start;
  const _PhotoViewer({required this.urls, required this.start});
  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _ctrl = PageController(initialPage: widget.start);
  late int _i = widget.start;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('Foto ${_i + 1} de ${widget.urls.length}'),
      ),
      body: PageView.builder(
        controller: _ctrl,
        itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() => _i = i),
        itemBuilder: (c, i) => InteractiveViewer(
          child: Center(child: PhotoThumb(url: widget.urls[i], fit: BoxFit.contain)),
        ),
      ),
    );
  }
}
