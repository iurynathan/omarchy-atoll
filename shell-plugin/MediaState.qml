import QtQuick

// MPRIS can briefly clear its metadata while switching tracks. Keep the last
// presentation until new metadata arrives; commands still target the live player.
Item {
 id:root
 property string sourceId:""
 property string snapshotSource:""
 property bool present:false
 property bool playing:false
 property string title:""
 property string artist:""
 property string art:""
 property var snapshot:null
 readonly property bool hasMedia:snapshot!==null
 onSourceIdChanged:update.restart()
 onPresentChanged:update.restart()
 onPlayingChanged:update.restart()
 onTitleChanged:update.restart()
 onArtistChanged:update.restart()
 onArtChanged:update.restart()
 Timer {
  id:update;interval:0
  onTriggered:{
   if(root.sourceId&&root.snapshotSource&&root.sourceId!==root.snapshotSource){
    root.snapshot=null
    releaseArt.stop()
   }
   if(!root.present||(!root.title&&!root.artist)){if(root.present&&root.playing)release.stop();else if(!release.running)release.start();return}
   release.stop()
   var cover=root.art|| (root.snapshot?root.snapshot.art:"")
   root.snapshotSource=root.sourceId
   root.snapshot={title:root.title,artist:root.artist,art:cover}
   if(root.art)releaseArt.stop();else if(!releaseArt.running)releaseArt.start()
  }
 }
 Timer { id:release;interval:1800;onTriggered:{root.snapshot=null;releaseArt.stop()} }
 Timer { id:releaseArt;interval:1800;onTriggered:if(root.snapshot&&!root.art)root.snapshot={title:root.snapshot.title,artist:root.snapshot.artist,art:""} }
}
