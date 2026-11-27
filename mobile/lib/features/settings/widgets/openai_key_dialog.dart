import 'package:material_ui/material_ui.dart';

/// Modal dialog for entering an OpenAI API key with proper controller disposal.
class OpenAiKeyDialog extends StatefulWidget {
  const OpenAiKeyDialog({super.key});

  static Future<String?> show(BuildContext context) => showDialog<String>(
    context: context,
    builder: (_) => const OpenAiKeyDialog(),
  );

  @override
  State<OpenAiKeyDialog> createState() => _OpenAiKeyDialogState();
}

class _OpenAiKeyDialogState extends State<OpenAiKeyDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Connect OpenAI'),
    content: TextField(
      controller: _controller,
      obscureText: true,
      autofocus: true,
      decoration: const InputDecoration(
        labelText: 'OpenAI API key',
        hintText: 'sk-…',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text.trim()),
        child: const Text('Save key'),
      ),
    ],
  );
}
