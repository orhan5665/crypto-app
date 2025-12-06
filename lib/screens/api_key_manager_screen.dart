import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crypto_app/services/ai_optimizer_service.dart';

class ApiKeyManagerScreen extends StatefulWidget {
  const ApiKeyManagerScreen({super.key});

  @override
  State<ApiKeyManagerScreen> createState() => _ApiKeyManagerScreenState();
}

class _ApiKeyManagerScreenState extends State<ApiKeyManagerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyController = TextEditingController();
  bool _isLoading = false;
  bool _hasApiKey = false;
  String _obfuscatedKey = '';

  @override
  void initState() {
    super.initState();
    _checkApiKey();
  }

  Future<void> _checkApiKey() async {
    setState(() {
      _isLoading = true;
    });
    final aiOptimizerService = Provider.of<AiOptimizerService>(context, listen: false);
    final apiKey = await aiOptimizerService.getApiKey();
    if (mounted) {
      setState(() {
        _hasApiKey = apiKey != null && apiKey.isNotEmpty;
        if (_hasApiKey) {
          _obfuscatedKey = '****${apiKey!.substring(apiKey.length - 4)}';
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _saveApiKey() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      final aiOptimizerService = Provider.of<AiOptimizerService>(context, listen: false);
      try {
        await aiOptimizerService.saveApiKey(_apiKeyController.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('API Key saved successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          _apiKeyController.clear();
          _checkApiKey();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error saving API Key: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _deleteApiKey() async {
    setState(() {
      _isLoading = true;
    });
    final aiOptimizerService = Provider.of<AiOptimizerService>(context, listen: false);
    try {
      await aiOptimizerService.deleteApiKey();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('API Key deleted successfully!'),
            backgroundColor: Colors.orange,
          ),
        );
        _checkApiKey();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting API Key: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gemini API Key'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _hasApiKey
                ? _buildKeyManagementView()
                : _buildKeyEntryView(),
      ),
    );
  }

  Widget _buildKeyManagementView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'You have an API key saved:',
          style: TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 16),
        Text(
          _obfuscatedKey,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 32),
        ElevatedButton.icon(
          onPressed: _deleteApiKey,
          icon: const Icon(Icons.delete),
          label: const Text('Delete API Key'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildKeyEntryView() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter your Gemini API key to use the AI Optimizer feature.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _apiKeyController,
            decoration: const InputDecoration(
              labelText: 'Gemini API Key',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your API key';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _saveApiKey,
            child: const Text('Save API Key'),
          ),
        ],
      ),
    );
  }
}
