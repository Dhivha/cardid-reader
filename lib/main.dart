import 'package:flutter/material.dart';
import 'services/card_reader_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NFC Card Reader',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF000080),
          primary: const Color(0xFF000080),
          secondary: Colors.white,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF000080),
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF000080),
            foregroundColor: Colors.white,
          ),
        ),
      ),
      home: const MyHomePage(title: 'NFC Card Reader Dashboard'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  late CardReaderService _cardReaderService;
  List<String> _availablePorts = [];
  String? _selectedPort;
  bool _isConnected = false;
  String _connectionStatus = 'Disconnected';
  String _latestCard = 'No cards scanned yet';
  String _latestTimestamp = 'Never';
  List<String> _cardHistory = [];

  @override
  void initState() {
    super.initState();
    _cardReaderService = CardReaderService();
    _refreshPorts();
    _setupListeners();
    _loadCardHistory();
  }

  void _setupListeners() {
    _cardReaderService.connectionStatusStream.listen((status) {
      setState(() {
        _connectionStatus = status;
        _isConnected = _cardReaderService.isConnected;
      });
    });

    _cardReaderService.latestCardStream.listen((card) async {
      final (cardId, timestamp) = await _cardReaderService.getLatestCardWithTimestamp();
      setState(() {
        _latestCard = cardId;
        _latestTimestamp = timestamp;
      });
      await _loadCardHistory();
    });
  }

  void _refreshPorts() {
    setState(() {
      _availablePorts = _cardReaderService.getAvailablePorts();
      if (_availablePorts.isNotEmpty && _selectedPort == null) {
        _selectedPort = _availablePorts.first;
      }
    });
  }

  Future<void> _loadCardHistory() async {
    final history = await _cardReaderService.loadCardsFromLocal();
    setState(() {
      _cardHistory = history.reversed.toList();
    });
  }

  void _connectToPort() async {
    if (_selectedPort != null) {
      final success = await _cardReaderService.connectToPort(_selectedPort!);
      if (success) {
        await _loadCardHistory();
      }
    }
  }

  void _disconnect() async {
    await _cardReaderService.disconnectFromPort();
  }

  void _clearHistory() async {
    await _cardReaderService.clearCardHistory();
    await _loadCardHistory();
    setState(() {
      _latestCard = 'No cards scanned yet';
      _latestTimestamp = 'Never';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.title),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Port Connection',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF000080),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButton<String>(
                            value: _selectedPort,
                            hint: const Text('Select Port'),
                            items: _availablePorts.map((port) {
                              return DropdownMenuItem<String>(
                                value: port,
                                child: Text(port),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedPort = value;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _refreshPorts,
                          child: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isConnected ? null : _connectToPort,
                            child: const Text('Connect'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isConnected ? _disconnect : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Disconnect'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _isConnected ? Colors.green[50] : Colors.red[50],
                        border: Border.all(
                          color: _isConnected ? Colors.green : Colors.red,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _connectionStatus,
                        style: TextStyle(
                          color: _isConnected ? Colors.green[800] : Colors.red[800],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Latest Card',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF000080),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _clearHistory,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Clear History'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF000080).withOpacity(0.1),
                        border: Border.all(color: const Color(0xFF000080)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Card ID: $_latestCard',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF000080),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Last Scanned: $_latestTimestamp',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                elevation: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text(
                        'Card History',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF000080),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _cardHistory.isEmpty
                          ? const Center(
                              child: Text(
                                'No cards scanned yet',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _cardHistory.length,
                              itemBuilder: (context, index) {
                                final entry = _cardHistory[index];
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFF000080),
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  title: Text(
                                    entry,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.credit_card,
                                    color: const Color(0xFF000080),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cardReaderService.dispose();
    super.dispose();
  }
}