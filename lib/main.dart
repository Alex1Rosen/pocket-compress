import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_compress/video_compress.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const PocketCompress());
class PocketCompress extends StatelessWidget {
  const PocketCompress({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pocket Compress', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF008577), brightness: Brightness.dark), useMaterial3: true),
    home: const CompressScreen(),
  );
}
class CompressScreen extends StatefulWidget {
  const CompressScreen({super.key});
  @override
  State<CompressScreen> createState() => _CompressScreenState();
}
class _CompressScreenState extends State<CompressScreen> {
  XFile? input;
  File? output;
  int originalBytes = 0, resultBytes = 0;
  bool busy = false;
  double progress = 0;
  String? error;
  VideoQuality quality = VideoQuality.MediumQuality;
  late final Subscription subscription;
  @override
  void initState() {
    super.initState();
    subscription = VideoCompress.compressProgress$.subscribe((value) {
      if (mounted) setState(() => progress = (value / 100).clamp(0, 1));
    });
  }
  @override
  void dispose() { subscription.unsubscribe(); super.dispose(); }
  String size(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  Future<void> pick() async {
    try {
      final video = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (video == null) return;
      final bytes = await video.length();
      if (mounted) setState(() { input = video; originalBytes = bytes; output = null; error = null; });
    } catch (e) { if (mounted) setState(() => error = 'Could not open video: $e'); }
  }
  Future<void> compress() async {
    if (input == null || busy) return;
    setState(() { busy = true; progress = 0; error = null; output = null; });
    try {
      final media = await VideoCompress.compressVideo(input!.path, quality: quality, deleteOrigin: false, includeAudio: true);
      final file = media?.file;
      if (file == null || !await file.exists()) throw StateError('Compression did not produce a video.');
      final bytes = await file.length();
      if (mounted) setState(() { output = file; resultBytes = bytes; });
    } catch (e) { if (mounted) setState(() => error = 'Compression failed: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> share(BuildContext context) async {
    try {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(ShareParams(files: [XFile(output!.path)], sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size));
    } catch (e) { if (mounted) setState(() => error = 'Could not export video: $e'); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pocket Compress')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.video_file_outlined, size: 76),
      const SizedBox(height: 24),
      Text('Smaller videos.\nEntirely on your phone.', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 12),
      const Text('No uploads. No account. Your original stays untouched. Keep this app open while compressing.'),
      const SizedBox(height: 28),
      OutlinedButton.icon(onPressed: busy ? null : pick, icon: const Icon(Icons.add), label: Text(input == null ? 'Choose a video' : 'Choose another video')),
      if (input != null) ...[
        const SizedBox(height: 16), Text(input!.name), Text('Original: ${size(originalBytes)}'),
        const SizedBox(height: 20),
        DropdownButtonFormField<VideoQuality>(initialValue: quality, decoration: const InputDecoration(labelText: 'Compression'), items: const [
          DropdownMenuItem(value: VideoQuality.LowQuality, child: Text('Smallest file')),
          DropdownMenuItem(value: VideoQuality.MediumQuality, child: Text('Balanced')),
          DropdownMenuItem(value: VideoQuality.HighestQuality, child: Text('Best quality')),
        ], onChanged: busy ? null : (value) => setState(() => quality = value!)),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: busy ? null : compress, icon: const Icon(Icons.compress), label: const Text('Compress video')),
      ],
      if (busy) ...[const SizedBox(height: 20), LinearProgressIndicator(value: progress), Text('${(progress * 100).round()}%')],
      if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      if (output != null) ...[
        const SizedBox(height: 24),
        Text('Ready: ${size(resultBytes)}', style: Theme.of(context).textTheme.titleLarge),
        Text(resultBytes < originalBytes ? '${((1 - resultBytes / originalBytes) * 100).round()}% smaller' : 'This video is already efficient; output is not smaller.'),
        const SizedBox(height: 12),
        Builder(builder: (context) => FilledButton.icon(onPressed: () => share(context), icon: const Icon(Icons.ios_share), label: const Text('Save to Files or share'))),
      ],
    ])),
  );
}
