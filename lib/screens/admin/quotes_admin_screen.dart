import 'package:flutter/material.dart';
import 'package:echoread/models/achievement.dart';
import 'package:echoread/supabase/echoread_service.dart';
import 'package:echoread/screens/admin/quote_edit_screen.dart';
import 'package:provider/provider.dart';
import 'package:echoread/providers/app_provider.dart';

class QuotesAdminScreen extends StatefulWidget {
  const QuotesAdminScreen({super.key});

  @override
  State<QuotesAdminScreen> createState() => _QuotesAdminScreenState();
}

class _QuotesAdminScreenState extends State<QuotesAdminScreen> {
  List<Quote> _quotes = [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadQuotes();
  }

  Future<void> _loadQuotes() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final list = await EchoreadService.getQuotes(limit: 200);
      setState(() {
        _quotes = list;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load quotes: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _deleteQuote(Quote quote) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Quote'),
        content: const Text('Are you sure you want to delete this quote? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await EchoreadService.deleteQuote(quote.id);
        await _loadQuotes();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Quote deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e')),
          );
        }
      }
    }
  }

  Future<void> _openEditor({Quote? existing}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => QuoteEditScreen(existing: existing)),
    );
    if (result == true) {
      await _loadQuotes();
      // Refresh home quotes immediately so the new quote shows up
      try {
        final app = Provider.of<AppProvider>(context, listen: false);
        await app.refreshQuotes();
      } catch (_) {/* ignore if provider tree not found here */}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Quotes'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadQuotes,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error.isNotEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(child: Text(_error)),
                      ),
                    ],
                  )
                : _quotes.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          Center(child: Text('No quotes yet. Tap + to add your first quote.')),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _quotes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final q = _quotes[index];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundImage: (q.imageUrl?.isNotEmpty == true)
                                    ? NetworkImage(q.imageUrl!)
                                    : null,
                                child: q.imageUrl?.isNotEmpty != true ? const Icon(Icons.format_quote) : null,
                              ),
                              title: Text(
                                q.text,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                q.bookTitle?.isNotEmpty == true 
                                  ? '${q.author} • ${q.bookTitle}'
                                  : q.author
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _openEditor(existing: q);
                                  } else if (value == 'delete') {
                                    _deleteQuote(q);
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [Icon(Icons.edit), SizedBox(width: 8), Text('Edit')],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [Icon(Icons.delete, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        label: const Text('Add Quote'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}