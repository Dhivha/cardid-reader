import 'dart:async';
import 'dart:io';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

class CardReaderService {
  SerialPort? _serialPort;
  SerialPortReader? _reader;
  StreamSubscription? _subscription;
  final String _separator = "|";
  String? _settingsFile;
  Timer? _cardDisplayTimer;
  
  final StreamController<String> _latestCardController = StreamController<String>.broadcast();
  final StreamController<String> _connectionStatusController = StreamController<String>.broadcast();
  
  Stream<String> get latestCardStream => _latestCardController.stream;
  Stream<String> get connectionStatusStream => _connectionStatusController.stream;
  
  bool get isConnected => _serialPort?.isOpen == true;
  String? currentPort;

  CardReaderService() {
    _initializeSettingsFile();
  }

  Future<void> _initializeSettingsFile() async {
    final directory = await getApplicationDocumentsDirectory();
    final appDataPath = Directory('${directory.path}/BestPaintsCardReader');
    await appDataPath.create(recursive: true);
    _settingsFile = '${appDataPath.path}/cards.txt';
  }

  List<String> getAvailablePorts() {
    try {
      return SerialPort.availablePorts;
    } catch (e) {
      return [];
    }
  }

  Future<bool> connectToPort(String portName) async {
    try {
      if (_serialPort != null && _serialPort!.isOpen) {
        await disconnectFromPort();
      }

      _serialPort = SerialPort(portName);
      
      if (!_serialPort!.openReadWrite()) {
        _connectionStatusController.add('❌ Failed to connect to $portName');
        return false;
      }

      final config = SerialPortConfig()
        ..baudRate = 9600
        ..bits = 8
        ..stopBits = 1
        ..parity = SerialPortParity.none;
      
      _serialPort!.config = config;
      
      _reader = SerialPortReader(_serialPort!);
      _subscription = _reader!.stream.listen((data) {
        final cardId = String.fromCharCodes(data).trim();
        if (cardId.isNotEmpty) {
          _onCardReceived(cardId);
        }
      });
      
      currentPort = portName;
      _connectionStatusController.add('✅ Connected to $portName');
      
      _startCardUpdateTimer();
      
      return true;
    } catch (e) {
      _connectionStatusController.add('❌ Connection failed: ${e.toString()}');
      return false;
    }
  }

  Future<void> disconnectFromPort() async {
    try {
      _stopCardUpdateTimer();
      
      await _subscription?.cancel();
      _subscription = null;
      
      _reader?.close();
      _reader = null;
      
      _serialPort?.close();
      _serialPort = null;
      
      currentPort = null;
      _connectionStatusController.add('🔌 Disconnected');
    } catch (e) {
      _connectionStatusController.add('Error disconnecting: ${e.toString()}');
    }
  }

  void _startCardUpdateTimer() {
    _cardDisplayTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      _notifyLatestCard();
    });
  }

  void _stopCardUpdateTimer() {
    _cardDisplayTimer?.cancel();
    _cardDisplayTimer = null;
  }

  void _onCardReceived(String cardId) {
    final timestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    final entry = '$cardId - $timestamp';
    
    _saveCardToLocal(entry);
    _latestCardController.add(cardId);
  }

  Future<void> _saveCardToLocal(String entry) async {
    try {
      final existingCards = await loadCardsFromLocal();
      existingCards.add(entry);
      
      final joined = existingCards.join(_separator);
      await File(_settingsFile!).writeAsString(joined);
    } catch (e) {
      print('Error saving card: ${e.toString()}');
    }
  }

  Future<List<String>> loadCardsFromLocal() async {
    try {
      final file = File(_settingsFile!);
      if (await file.exists()) {
        final saved = await file.readAsString();
        if (saved.isNotEmpty) {
          return saved.split(_separator).where((s) => s.isNotEmpty).toList();
        }
      }
    } catch (e) {
      print('Error loading cards: ${e.toString()}');
    }
    
    return [];
  }

  Future<String?> getLatestCard() async {
    final cards = await loadCardsFromLocal();
    if (cards.isNotEmpty) {
      final latestEntry = cards.last;
      final parts = latestEntry.split(' - ');
      if (parts.isNotEmpty) {
        return parts[0].trim();
      }
    }
    return null;
  }

  Future<(String, String)> getLatestCardWithTimestamp() async {
    final cards = await loadCardsFromLocal();
    if (cards.isNotEmpty) {
      final latestEntry = cards.last;
      final parts = latestEntry.split(' - ');
      if (parts.length >= 2) {
        return (parts[0].trim(), parts[1].trim());
      }
    }
    return ('No cards scanned yet', 'Never');
  }

  Future<void> _notifyLatestCard() async {
    final latestCard = await getLatestCard();
    if (latestCard != null && latestCard.isNotEmpty) {
      _latestCardController.add(latestCard);
    }
  }

  Future<void> clearCardHistory() async {
    try {
      final file = File(_settingsFile!);
      if (await file.exists()) {
        await file.delete();
      }
      _latestCardController.add('No cards scanned yet');
    } catch (e) {
      print('Error clearing history: ${e.toString()}');
    }
  }

  void dispose() {
    _stopCardUpdateTimer();
    disconnectFromPort();
    _latestCardController.close();
    _connectionStatusController.close();
  }
}