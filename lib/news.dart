import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});
  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  String topic = 'Tout';
  late Future<dynamic> items = api('news', {'topic': topic});

  Future<void> reload() async {
    setState(() {
      items = api('news', {'topic': topic});
    });
    try {
      await items;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Wrap(spacing: 6, children: [
          for (final t in ['Tout', 'Football', 'Basket', 'Baseball', 'NFL'])
            ChoiceChip(
                label: Text(t),
                selected: topic == t,
                onSelected: (_) {
                  topic = t;
                  reload();
                }),
        ]),
        Expanded(
          child: FutureBuilder<dynamic>(
            future: items,
            builder: (_, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = s.data as List? ?? [];
              return RefreshIndicator(
                onRefresh: reload,
                child: ListView(children: [
                  if (s.hasError) ListTile(title: Text('${s.error}')),
                  for (final n in list)
                    ListTile(
                      title: Text('${n['title']}'),
                      subtitle: Text('${n['source']}  ${n['date']}'),
                      onTap: () {
                        final url = Uri.tryParse('${n['link']}');
                        if (url != null && url.scheme == 'https') {
                          launchUrl(url, mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                ]),
              );
            },
          ),
        ),
      ]);
}
