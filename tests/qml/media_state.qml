import QtQuick
import Quickshell
import "../../shell-plugin" as Island

ShellRoot {
  property int step: 0

  Island.MediaState {
    id: media
    sourceId: "first"
    present: true
    playing: true
    title: "First track"
    artist: "Artist"
    art: "file:///first.png"
  }

  Timer {
    interval: 100
    running: true
    repeat: true
    onTriggered: {
      step++
      if (step === 1) {
        if (!media.hasMedia) throw new Error("Initial media missing")
        media.title = ""
        media.artist = ""
        media.art = ""
      }
      if (step === 23) {
        if (!media.hasMedia || media.snapshot.art !== "file:///first.png" || media.snapshot.title !== "First track")
          throw new Error("Metadata gap collapsed media")
        media.title = "Second track"
        media.artist = "Artist"
      }
      if (step === 24) {
        if (!media.hasMedia || media.snapshot.art !== "file:///first.png" || media.snapshot.title !== "Second track")
          throw new Error("Cover gap collapsed media")
        media.art = "file:///second.png"
      }
      if (step === 25) {
        if (media.snapshot.art !== "file:///second.png")
          throw new Error("New cover not adopted")
        media.present = false
        media.title = ""
        media.artist = ""
        media.art = ""
      }
      if (step === 27 && !media.hasMedia)
        throw new Error("Player reconnect gap collapsed media")
      if (step === 45) {
        if (media.hasMedia) throw new Error("Closed player retained indefinitely")
        media.present = true
        media.title = "New cover"
        media.art = "file:///first.png"
      }
      if (step === 47) {
        media.sourceId = "second"
        media.title = "Other player"
        media.art = ""
      }
      if (step === 48) {
        if (!media.hasMedia || media.snapshot.title !== "Other player" || media.snapshot.art !== "")
          throw new Error("Cover leaked between players")
        console.log("ISLAND_MEDIA_RUNTIME_OK")
        Qt.quit()
      }
    }
  }
}
