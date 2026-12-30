import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Quote {
  Quote({required this.text, required this.author});

  final String text;
  final String author;

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
    text: json['quote'] as String,
    author: json['author'] as String,
  );
}

Future<List<Quote>> fetchQuotes() async {
  final response = await http
      .get(Uri.parse('https://dummyjson.com/quotes?limit=20'))
      .timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) {
    throw Exception('Server returned ${response.statusCode}');
  }
  final data = jsonDecode(response.body) as Map<String, dynamic>;
  return (data['quotes'] as List)
      .map((q) => Quote.fromJson(q as Map<String, dynamic>))
      .toList();
}

class QuotesScreen extends StatefulWidget {
  const QuotesScreen({super.key});

  @override
  State<QuotesScreen> createState() => _QuotesScreenState();
}

class _QuotesScreenState extends State<QuotesScreen> {
  late Future<List<Quote>> _quotes = fetchQuotes();

  Future<void> _reload() async {
    final next = fetchQuotes();
    setState(() {
      _quotes = next;
    });
    try {
      await next;
    } catch (_) {
      // The FutureBuilder shows the error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Quotes')),
      body: FutureBuilder<List<Quote>>(
        future: _quotes,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off, size: 64),
                  const Text('Could not load quotes'),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _reload,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          final quotes = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: quotes.length,
              itemBuilder: (context, i) => Card(
                child: ListTile(
                  leading: const Icon(Icons.format_quote),
                  title: Text(quotes[i].text),
                  subtitle: Text(quotes[i].author),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}