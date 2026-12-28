import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Runs "framework-dots-settings screens fill": a screen never seen before gets the first one's wallpaper
P5Support.DataSource {
    engine: "executable"
    onNewData: source => disconnectSource(source)
    function run() { connectSource("\"$HOME/.local/bin/framework-dots-settings\" screens fill >/dev/null 2>&1 # " + Date.now()) }
}
