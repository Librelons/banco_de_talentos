import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import 'work_gallery.dart';

/// Gerenciador das fotos do PRÓPRIO perfil: adicionar e apagar.
/// Só deve ser mostrado depois que o perfil já foi salvo (a foto aponta para profiles.id).
class PhotoManager extends StatefulWidget {
  const PhotoManager({super.key});
  @override
  State<PhotoManager> createState() => _PhotoManagerState();
}

class _PhotoManagerState extends State<PhotoManager> {
  List<Map<String, dynamic>> _photos = []; // id, path
  bool _loading = true, _busy = false;
  String? _msg;

  String get _uid => supa.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await supa
          .from('work_photos')
          .select('id,path')
          .eq('profile_id', _uid)
          .order('created_at');
      if (mounted) setState(() => _photos = List<Map<String, dynamic>>.from(data));
    } catch (_) {
      if (mounted) setState(() => _msg = 'Não foi possível carregar suas fotos.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _ext(String name) {
    final e = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    return const {'jpg', 'jpeg', 'png', 'webp'}.contains(e) ? (e == 'jpeg' ? 'jpg' : e) : 'jpg';
  }

  String _mime(String ext) =>
      ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg');

  Future<void> _add() async {
    if (_photos.length >= maxWorkPhotos) return;
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      // Reduz o tamanho ANTES de enviar: economiza o plano de dados de quem envia
      // e o 3G de quem vai ver.
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 70,
    );
    if (x == null) return;

    setState(() { _busy = true; _msg = null; });
    final ext = _ext(x.name);
    final path = '$_uid/${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}.$ext';
    try {
      final bytes = await x.readAsBytes();
      if (bytes.length > 1024 * 1024) {
        setState(() => _msg = 'Essa foto ficou muito grande. Escolha outra.');
        return;
      }
      await supa.storage
          .from(workBucket)
          .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: _mime(ext)));
      try {
        await supa.from('work_photos').insert({'profile_id': _uid, 'path': path});
      } catch (e) {
        // Não deixa arquivo "órfão" no Storage se o registro falhou.
        await supa.storage.from(workBucket).remove([path]);
        rethrow;
      }
      await _load();
    } catch (_) {
      if (mounted) {
        setState(() => _msg = 'Não foi possível enviar a foto. Verifique a conexão e tente de novo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> photo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Apagar esta foto?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Apagar')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() { _busy = true; _msg = null; });
    try {
      await supa.from('work_photos').delete().eq('id', photo['id']);
      await supa.storage.from(workBucket).remove([photo['path'] as String]);
      await _load();
    } catch (_) {
      if (mounted) setState(() => _msg = 'Não foi possível apagar a foto agora.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final full = _photos.length >= maxWorkPhotos;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Fotos dos seus trabalhos', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      Text('${_photos.length} de $maxWorkPhotos fotos'),
      const SizedBox(height: 12),
      if (_loading)
        const Center(child: CircularProgressIndicator())
      else if (_photos.isNotEmpty)
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _photos.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
          itemBuilder: (c, i) => Stack(fit: StackFit.expand, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: PhotoThumb(url: workPhotoUrl(_photos[i]['path'] as String)),
            ),
            Positioned(
              top: 2,
              right: 2,
              child: IconButton.filled(
                tooltip: 'Apagar foto',
                onPressed: _busy ? null : () => _delete(_photos[i]),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          ]),
        ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: (_busy || full) ? null : _add,
        icon: _busy
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.add_a_photo_outlined),
        label: Text(full ? 'Limite de fotos atingido' : 'Adicionar foto'),
      ),
      if (_msg != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_msg!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
    ]);
  }
}
