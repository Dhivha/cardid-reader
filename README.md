# NFC Card Reader

A Flutter desktop application for Windows that connects to USB NFC card readers via serial ports.

## Features

- **Port Management**: List and connect to available serial ports
- **Real-time Card Reading**: Automatically detect and display NFC cards as they are scanned
- **Card History**: Keep track of all scanned cards with timestamps
- **Clean UI**: Navy blue and white color scheme with intuitive interface
- **Local Storage**: Cards are stored locally in documents folder

## Requirements

- Windows 10/11
- Flutter 3.0+
- USB NFC card reader that communicates via serial port at 9600 baud

## Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Enable Windows Developer Mode for proper plugin support
4. Run the app:
   ```bash
   flutter run -d windows
   ```

## Usage

1. **Connect Reader**: Select your NFC reader's COM port from the dropdown
2. **Start Scanning**: Click "Connect" to begin receiving card data
3. **View Cards**: Latest scanned card appears prominently, with full history below
4. **Manage Data**: Clear history as needed

## Architecture

- `CardReaderService`: Handles serial communication and data persistence
- `main.dart`: Main UI with port selection, connection status, and card display
- Local file storage in user's Documents folder

## Serial Protocol

The app expects NFC card IDs to be sent over serial at 9600 baud, one card per line.
