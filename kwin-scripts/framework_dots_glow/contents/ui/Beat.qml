import QtQuick
import QtWebSockets

// Dot Glow's line to framework-dots-beat, for Pulse to music (loaded by Glow.qml, only once it's needed)
WebSocket {
    signal heard(string m)
    signal lost()
    onTextMessageReceived: m => heard(m)
    onStatusChanged: if ((status === WebSocket.Closed || status === WebSocket.Error) && active) lost()
}
