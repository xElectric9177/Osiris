import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: root
  moduleName: "amendale.media"

  // Request the first-party id; the shell's resolveEnabledId() maps it to the
  // enabled clone (amendale.media). firstPartyServiceFor() only accepts the
  // built-in ids in its allowlist, so passing the clone id returns null.
  readonly property var mediaService: bar?.shell?.firstPartyServiceFor("omarchy.media")
  readonly property var activePlayer: mediaService ? mediaService.activePlayer : null
  readonly property var sourcePlayers: mediaService ? mediaService.sourcePlayers : []

  readonly property bool hasMedia: activePlayer !== null && (activePlayer.trackTitle || activePlayer.trackArtist)
  readonly property bool isPlaying: !!activePlayer && !!activePlayer.isPlaying
  readonly property string playIcon: activePlayer && activePlayer.isPlaying ? "󰏤" : "󰐊"
  readonly property string title: activePlayer ? (activePlayer.trackTitle || "") : ""
  readonly property string artist: activePlayer ? (activePlayer.trackArtist || "") : ""

  readonly property real trackLength: activePlayer && activePlayer.lengthSupported ? activePlayer.length : 0
  readonly property bool hasProgress: activePlayer && activePlayer.positionSupported && activePlayer.lengthSupported && trackLength > 0

  // MPRIS only pushes position updates on seeks/play-pause, not every second,
  // so track a local base position + timestamp and interpolate between
  // updates while playing, resyncing whenever the backend actually changes.
  property real trackPositionBase: 0
  property real trackPositionBaseTime: 0
  property int _positionTick: 0

  readonly property real trackPosition: {
    var _tick = root._positionTick
    if (!root.activePlayer || !root.activePlayer.positionSupported) return 0
    if (!root.activePlayer.isPlaying) return root.trackPositionBase
    var elapsed = (Date.now() - root.trackPositionBaseTime) / 1000
    var value = root.trackPositionBase + elapsed
    return root.trackLength > 0 ? Math.min(root.trackLength, value) : value
  }

  function formatTrackTime(seconds) {
    var total = Math.max(0, Math.floor(seconds))
    var m = Math.floor(total / 60)
    var s = total % 60
    return m + ":" + (s < 10 ? "0" : "") + s
  }

  function resyncTrackPosition() {
    root.trackPositionBase = root.activePlayer ? root.activePlayer.position : 0
    root.trackPositionBaseTime = Date.now()
  }

  property bool popupOpen: false
  onPopupOpenChanged: if (popupOpen) root.resyncTrackPosition()

  readonly property int visualizerBarCount: 24
  property var visualizerBars: []
  readonly property bool acceptsUnderFullscreen: true
  readonly property bool scrolling: scrollAnim.running

  function close() { popupOpen = false }
  property real maxLabelWidth: 180

  visible: hasMedia
  implicitWidth: hasMedia ? row.implicitWidth + Style.space(14) : 0
  implicitHeight: barSize

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.space(6)

    Text {
      id: glyph
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      text: root.playIcon
      // Only the dimming of a paused player is faded here: the bar fades
      // its foreground itself, and a second fade on top would trail it.
      property real dim: activePlayer && activePlayer.isPlaying ? 1 : 1.5
      color: Qt.darker(root.bar.barForeground, dim)
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.body
      Behavior on dim {
        enabled: !root.bar || root.bar.foregroundAnimationEnabled
        NumberAnimation { duration: Style.duration(160) }
      }
    }

    Item {
      id: scrollClip
      width: Math.min(root.maxLabelWidth, labelText.implicitWidth)
      height: glyph.height
      clip: true
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.bar.vertical && root.title !== ""

      Text {
        id: labelText
        // Collapse whitespace runs. MPRIS titles sometimes carry embedded
        // newlines (Brave currently reports "LATIN MAFIA\n Fred again.. -
        // Alvafro"), which quietly turns this into a two-line Text inside a
        // single-line-height clip: the second line is invisible and
        // implicitWidth measures only the longest line, not the whole string.
        textFormat: Text.PlainText
        text: (root.title + (root.artist ? "  ·  " + root.artist : "")).replace(/\s+/g, " ")
        color: root.bar.barForeground
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter

        // Text metrics take a couple of layout passes to settle (font
        // loading, subpixel reflow) and change again on every track change,
        // so implicitWidth is volatile. Binding the animation's from/to/
        // duration live to it means every jump implicitly restarts the
        // animation — it never gets far enough to be visible. Debounce: wait
        // for implicitWidth to stop changing for a beat, then snapshot a
        // stable scroll span. Re-fires on every text change too (not just
        // needsScroll flips), so a long track changing to another long track
        // still gets fresh distances instead of the previous track's stale
        // ones.
        property bool needsScroll: false

        // Suspended while the popup is open (the full title is shown there) and
        // on a vertical bar, where there is no room to scroll into. Each frame
        // of the scroll redraws the bar, so (as stock does since 4.5) it also
        // only runs while the track is playing and the bar is on screen.
        readonly property bool scrollAllowed: !root.popupOpen && !root.bar.vertical
          && root.isPlaying && root.visible && !root.bar.barHidden && !Style.reduceMotion

        onImplicitWidthChanged: settleTimer.restart()
        onTextChanged: settleTimer.restart()
        onScrollAllowedChanged: applyScroll()

        // Drive the animation imperatively rather than binding a
        // `NumberAnimation on x` value source to properties assigned here.
        //
        // That earlier shape had an ordering trap that stopped the scroll
        // outright: `needsScroll` was assigned first, which flipped the value
        // source's `running` binding true *before* from/to were assigned on the
        // following lines — so it captured the initial 0 -> 0 span and looped
        // over zero distance. Changing from/to on a running animation does not
        // restart it, and `needsScroll` then stayed true from one track to the
        // next, so `running` never went false -> true again and the real
        // distances were never picked up. Explicit stop/start has no such
        // ordering dependency and re-arms cleanly on every track change.
        function applyScroll() {
          scrollAnim.stop()
          needsScroll = implicitWidth > scrollClip.width
          if (!needsScroll || !scrollAllowed) {
            x = 0
            return
          }
          scrollAnim.from = scrollClip.width
          scrollAnim.to = -implicitWidth
          // Constant speed rather than constant duration, so a long title
          // doesn't race past faster than a short one.
          scrollAnim.duration = Style.duration(Math.max(6000, implicitWidth * 25))
          scrollAnim.start()
        }

        // Text metrics take a couple of layout passes to settle (font loading,
        // subpixel reflow) and change again on every track change, so
        // implicitWidth is volatile. Wait for it to stop moving for a beat
        // before snapshotting the span.
        Timer {
          id: settleTimer
          interval: 150
          onTriggered: labelText.applyScroll()
        }

        NumberAnimation {
          id: scrollAnim
          target: labelText
          property: "x"
          loops: Animation.Infinite
          easing.type: Easing.Linear
        }
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: root.activePlayer ? Qt.PointingHandCursor : Qt.ArrowCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

    onClicked: function(mouse) {
      if (!root.activePlayer) return
      if (mouse.button === Qt.MiddleButton) {
        if (root.mediaService) root.mediaService.runAction("next", false)
      } else if (mouse.button === Qt.RightButton) {
        if (root.mediaService) root.mediaService.runAction("playPause", false)
      } else {
        root.popupOpen = !root.popupOpen
      }
    }
    onWheel: function(wheel) {
      if (!root.activePlayer) return
      if (wheel.angleDelta.y > 0 && root.mediaService) root.mediaService.runAction("previous", false)
      else if (wheel.angleDelta.y < 0 && root.mediaService) root.mediaService.runAction("next", false)
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.hasMedia ? (root.title + (root.artist ? " — " + root.artist : "")) : "")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  Connections {
    target: root.activePlayer
    function onPositionChanged() { root.resyncTrackPosition() }
    function onIsPlayingChanged() { root.resyncTrackPosition() }
  }

  Timer {
    interval: 500
    running: root.popupOpen && root.activePlayer && root.activePlayer.isPlaying
    repeat: true
    onTriggered: root._positionTick++
  }

  // Live spectrum from whatever's currently playing through the system's
  // default audio output (the standard scope for a desktop cava widget —
  // not literally scoped to just this MPRIS player, though in practice
  // that's almost always the same thing). Only runs while the popup is open
  // and something's actually playing.
  Process {
    id: cavaProc
    running: root.popupOpen && root.activePlayer && root.activePlayer.isPlaying
    command: ["cava", "-p", Quickshell.env("HOME") + "/.config/cava/config.osiris"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = line.split(";")
        var vals = []
        for (var i = 0; i < parts.length; i++) {
          if (parts[i] === "") continue
          var n = parseInt(parts[i], 10)
          vals.push(isNaN(n) ? 0 : n)
        }
        if (vals.length > 0) root.visualizerBars = vals
      }
    }
    onRunningChanged: if (!running) root.visualizerBars = []
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      anchors.fill: parent
      spacing: Style.space(10)

      Row {
        spacing: Style.space(10)
        width: parent.width

        BorderSurface {
          width: Style.space(64)
          height: Style.space(64)
          radius: Style.space(14)
          clip: true
          color: Style.normalFillFor(root.bar.foreground, Commons.Color.accent)
          borderSpec: Border.controlSpec("normal", root.bar.foreground, Commons.Color.accent)

          Item {
            id: artMask
            anchors.fill: parent
            anchors.margins: Style.space(2)
            visible: false
            layer.enabled: true

            Rectangle {
              anchors.fill: parent
              radius: Style.space(12)
              color: "white"
            }
          }

          Item {
            anchors.fill: parent
            anchors.margins: Style.space(2)
            layer.enabled: true
            layer.smooth: true
            layer.effect: MultiEffect {
              maskEnabled: true
              maskSource: artMask
              maskThresholdMin: 0.3
              maskSpreadAtMin: 0.3
            }

            // Decode the art at the size it is drawn, not the size the player
            // serves it at. The popup is built on every monitor at startup.
            SizedImage {
              id: albumArt
              anchors.fill: parent
              crop: true
              url: root.activePlayer && root.activePlayer.trackArtUrl ? root.activePlayer.trackArtUrl : ""
              visible: url != ""
            }
          }

          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            visible: albumArt.status !== Image.Ready
            text: "󰝚"
            color: root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.displayLarge
          }
        }

        Column {
          spacing: Style.space(4)
          width: parent.width - Style.space(74)

          Text {
            textFormat: Text.PlainText
            text: root.title || I18n.t("media.nothingPlaying")
            color: root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.subtitle
            font.bold: true
            elide: Text.ElideRight
            width: parent.width
          }

          Text {
            textFormat: Text.PlainText
            text: root.artist
            color: Qt.darker(root.bar.foreground, 1.3)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
            width: parent.width
            visible: text !== ""
          }

          Text {
            textFormat: Text.PlainText
            text: root.activePlayer && root.activePlayer.trackAlbum ? root.activePlayer.trackAlbum : ""
            color: Qt.darker(root.bar.foreground, 1.6)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
            width: parent.width
            visible: text !== ""
          }
        }
      }

      Column {
        width: parent.width
        spacing: Style.space(4)
        visible: root.hasProgress

        Item {
          id: visualizer
          width: parent.width
          height: Style.space(28)

          readonly property real barGap: Style.space(2)
          readonly property real barWidth: (width - (root.visualizerBarCount - 1) * barGap) / root.visualizerBarCount

          Repeater {
            model: root.visualizerBarCount

            Rectangle {
              required property int index
              readonly property real level: index < root.visualizerBars.length ? root.visualizerBars[index] : 0

              x: index * (visualizer.barWidth + visualizer.barGap)
              anchors.bottom: parent.bottom
              width: visualizer.barWidth
              height: Math.max(visualizer.barWidth, (level / 100) * visualizer.height)
              radius: width / 2
              color: Commons.Color.accent

              Behavior on height {
                NumberAnimation { duration: 70; easing.type: Easing.OutQuad }
              }
            }
          }
        }

        Item {
          width: parent.width
          height: elapsedLabel.implicitHeight

          Text {
            id: elapsedLabel
            anchors.left: parent.left
            text: root.formatTrackTime(root.trackPosition)
            color: Qt.darker(root.bar.foreground, 1.3)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
          }

          Text {
            anchors.right: parent.right
            text: root.formatTrackTime(root.trackLength)
            color: Qt.darker(root.bar.foreground, 1.3)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)
        // Transport controls keep previous, play, next in every language,
        // matching their glyphs; media controls are not mirrored.
        LayoutMirroring.enabled: false
        LayoutMirroring.childrenInherit: true

        Button {
          iconText: "󰒮"
          foreground: root.bar.foreground
          horizontalPadding: Style.spacing.controlPaddingX
          verticalPadding: Style.spacing.controlPaddingY
          enabled: root.activePlayer && root.activePlayer.canGoPrevious
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("previous", false, root.mediaService.playerKey(root.activePlayer))
        }

        Button {
          iconText: root.activePlayer && root.activePlayer.isPlaying ? "󰏤" : "󰐊"
          foreground: root.bar.foreground
          horizontalPadding: Style.spacing.panelGap
          verticalPadding: Style.spacing.controlPaddingY
          iconSize: Style.font.iconLarge
          enabled: root.activePlayer && (root.activePlayer.canTogglePlaying || root.activePlayer.canPlay || root.activePlayer.canPause)
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("playPause", false, root.mediaService.playerKey(root.activePlayer))
        }

        Button {
          iconText: "󰒭"
          foreground: root.bar.foreground
          horizontalPadding: Style.spacing.controlPaddingX
          verticalPadding: Style.spacing.controlPaddingY
          enabled: root.activePlayer && root.activePlayer.canGoNext
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("next", false, root.mediaService.playerKey(root.activePlayer))
        }
      }

      PanelSeparator {
        visible: root.sourcePlayers.length > 1
        foreground: root.bar.foreground
      }

      Column {
        id: sourceList
        visible: root.sourcePlayers.length > 1
        width: parent.width
        spacing: Style.space(4)

        Repeater {
          model: root.sourcePlayers

          BorderSurface {
            id: sourceRow
            required property var modelData

            readonly property var player: modelData
            readonly property bool selected: root.activePlayer && player
              && root.mediaService.playerKey(root.activePlayer) === root.mediaService.playerKey(player)
            readonly property string sourceTitle: player ? (player.trackTitle || player.identity || player.desktopEntry || I18n.t("media.mediaSource")) : I18n.t("media.mediaSource")
            readonly property string sourceDetail: player && player.trackArtist ? player.trackArtist : (player && player.identity ? player.identity : "")

            width: sourceList.width
            height: sourceInner.implicitHeight + Style.space(10)
            radius: Style.space(10)
            color: selected ? Style.selectedFillFor(root.bar.foreground, Commons.Color.accent) : "transparent"
            borderSpec: selected ? Border.controlSpec("normal", root.bar.foreground, Commons.Color.accent) : Border.none()

            Row {
              id: sourceInner
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              anchors.leftMargin: sourceRow.borderLeft + Style.space(8)
              anchors.rightMargin: sourceRow.borderRight + Style.space(8)
              spacing: Style.space(8)

              Text {
                textFormat: Text.PlainText
                text: sourceRow.player && sourceRow.player.isPlaying ? "󰏤" : "󰐊"
                color: root.bar.foreground
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.body
                width: Style.space(18)
                horizontalAlignment: Text.AlignHCenter
                anchors.verticalCenter: parent.verticalCenter
              }

              Column {
                width: parent.width - Style.space(26)
                spacing: Style.space(1)
                anchors.verticalCenter: parent.verticalCenter

                Text {
                  textFormat: Text.PlainText
                  text: sourceRow.sourceTitle
                  color: root.bar.foreground
                  font.family: root.bar.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  font.bold: sourceRow.selected
                  elide: Text.ElideRight
                  width: parent.width
                }

                Text {
                  textFormat: Text.PlainText
                  text: sourceRow.sourceDetail
                  color: Qt.darker(root.bar.foreground, 1.5)
                  font.family: root.bar.fontFamily
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                  width: parent.width
                  visible: text !== ""
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: if (root.mediaService) root.mediaService.selectPlayer(root.mediaService.playerKey(sourceRow.player))
            }
          }
        }
      }
    }
  }
}
