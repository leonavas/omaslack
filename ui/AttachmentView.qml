import QtQuick
import qs.Ui
import "../lib/Registry.js" as Reg
import "../lib/Util.js" as U
import "../lib/Model.js" as Model

// A legacy attachment (or link unfurl, or shared message): a colored bar
// and, beside it, the service, author, title, text, fields, image, footer.
Row {
  id: av
  property var app: Reg.service
  property var win
  property var ws
  property string conv: ""
  property var att: null
  property var linkHandler: null
  property var imageSource: null
  property var msg: null
  // The message row it's in, whose left margin takes the ✕; none: no ✕.
  property Item gutter: null
  // MessageBody.press: what an app's button does.
  property var pressHandler: null
  readonly property var t: app ? app.theme : null
  spacing: t ? t.sp(12) : 12

  readonly property color barColor: !att || !t ? "transparent" : (att.color === "good" ? t.green : att.color === "warning" ? t.yellow : att.color === "danger" ? t.red : (att.color ? att.color : t.alpha(t.fg, 0.25)))

  readonly property bool removable: !!gutter && !!att && att.id !== "" && !!msg && !!ws && conv !== "" && Model.isMine(msg, ws.me.id)

  readonly property point gutterPos: {
    var x = 0, y = 0
    for (var p = av; p && p !== av.gutter; p = p.parent) { x += p.x; y += p.y }
    return Qt.point(x, y)
  }

  HoverHandler { id: hover; enabled: av.removable }

  Rectangle {
    width: av.t ? av.t.sp(4) : 4; height: col.height; radius: 2; color: av.barColor

    // The ✕ left of the bar, as Slack. It lives in the row (`gutter`): Qt
    // 6.12 sends no mouse to an item out of its parents' bounds, nor to one
    // moved to another parent after it's made (so MessageBody hands the
    // row in up front).
    Item {
      parent: av.gutter || av
      visible: av.removable
      x: av.gutterPos.x - width
      y: av.gutterPos.y
      width: av.t ? av.t.sp(28) : 28
      height: av.height
      HoverHandler { id: gutterHover }
      Item {
        anchors.right: parent.right
        width: av.t ? av.t.sp(24) : 24
        height: width
        opacity: hover.hovered || gutterHover.hovered ? 1 : 0
        Glyph {
          anchors.centerIn: parent
          inkCentered: true
          app: av.app
          icon: "󰅖"
          size: av.t ? av.t.fsSmall : 12
          color: !av.t ? "gray" : removeMa.containsMouse ? av.t.fg : av.t.fgDim
        }
        MouseArea {
          id: removeMa
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            var conv = av.conv, ts = av.msg.ts, id = av.att.id, ws = av.ws
            av.win.dialog("confirm", { title: av.app.tr("Remove preview?", "Remover pré-visualização?"), text: "",
                                       confirm: av.app.tr("Remove", "Remover"), danger: true,
                                       action: function() { ws.removeAttachment(conv, ts, id) } })
          }
        }
        PanelToolTip { visible: removeMa.containsMouse; text: av.app.tr("Remove preview", "Remover pré-visualização") }
      }
    }
  }

  Column {
    id: col
    width: av.width - (av.t ? av.t.sp(16) : 16)
    spacing: av.t ? av.t.sp(4) : 4
    visible: !!av.att && !!av.t

    RichText {
      visible: !!av.att && av.att.pretext !== ""
      width: parent.width
      app: av.app
      html: av.att ? av.att.pretext : ""
      onLink: url => av.linkHandler(url)
    }
    Row {
      visible: !!av.att && (av.att.service !== "" || av.att.author !== "")
      spacing: av.t ? av.t.sp(6) : 6
      // Pictures from other sites only while Preferences lets them (MessageBody.shows).
      Image {
        visible: !!av.att && (av.att.serviceIcon || av.att.authorIcon) !== "" && inner.shows(av.att.authorIcon || av.att.serviceIcon)
        source: visible ? av.imageSource(av.att.authorIcon || av.att.serviceIcon || "") : ""
        width: av.t ? av.t.sp(16) : 16; height: width
        asynchronous: true
        anchors.verticalCenter: parent.verticalCenter
      }
      Text {
        text: av.att ? (av.att.author || av.att.service) : ""
        textFormat: Text.PlainText
        MouseArea { anchors.fill: parent; enabled: !!av.att && av.att.authorLink !== ""; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: av.linkHandler(av.att.authorLink) }
        color: av.t ? av.t.fg : "white"
        font.family: av.t ? av.t.font : "monospace"
        font.pixelSize: av.t ? av.t.fsSmall + 1 : 12
        font.bold: true
        anchors.verticalCenter: parent.verticalCenter
      }
    }
    RichText {
      visible: !!av.att && av.att.title !== ""
      width: parent.width
      app: av.app
      html: !av.att ? "" : (av.att.titleLink && av.att.title.indexOf("<a ") < 0 ? "<a href=\"" + U.escapeHtml(av.att.titleLink) + "\" style=\"color:" + av.t.html.link + ";text-decoration:none;\"><b>" + av.att.title + "</b></a>" : "<b>" + av.att.title + "</b>")
      onLink: url => av.linkHandler(url)
    }
    Item {
      id: bodyBox
      readonly property real full: Math.max(inner.implicitHeight, thumb.visible ? thumb.height : 0)
      readonly property real cap: av.t ? av.t.sp(220) : 220
      readonly property bool long: full > cap + (av.t ? av.t.sp(40) : 40)
      property bool expanded: false
      width: parent.width
      height: long && !expanded ? cap : full
      clip: long && !expanded
      visible: inner.parts.length > 0 || thumb.visible
      MessageBody {
        id: inner
        width: parent.width - (thumb.visible ? thumb.width + av.t.sp(10) : 0)
        app: av.app
        win: av.win
        ws: av.ws
        conv: av.conv
        msg: av.msg
        parts: av.att ? av.att.parts : []
      }
      Image {
        id: thumb
        visible: !!av.att && av.att.thumb !== "" && !av.att.image && inner.shows(av.att.thumb)
        anchors.right: parent.right
        width: av.t ? av.t.sp(72) : 72; height: width
        source: visible ? av.imageSource(av.att.thumb) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
      }
    }
    Text {
      visible: bodyBox.visible && bodyBox.long
      text: bodyBox.expanded ? av.app.tr("Show less", "Mostrar menos") : av.app.tr("Show more", "Mostrar mais")
      textFormat: Text.PlainText
      color: moreMa.containsMouse ? av.t.fgBright : av.t.link
      font.family: av.t ? av.t.font : "monospace"
      font.pixelSize: av.t ? av.t.fsText : 14
      MouseArea { id: moreMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bodyBox.expanded = !bodyBox.expanded }
    }
    // Short fields two by two, long ones across.
    Flow {
      visible: !!av.att && av.att.fields.length > 0
      spacing: av.t ? av.t.sp(16) : 16
      width: parent.width
      Repeater {
        model: av.att ? av.att.fields : []
        delegate: Column {
          required property var modelData
          width: modelData.short ? Math.floor((col.width - av.t.sp(16)) / 2) - 1 : col.width
          spacing: 2
          RichText { width: parent.width; app: av.app; html: "<b>" + modelData.title + "</b>"; size: av.t.fsSmall + 1; onLink: url => av.linkHandler(url) }
          RichText { width: parent.width; app: av.app; html: modelData.html; onLink: url => av.linkHandler(url) }
        }
      }
    }
    SlackImage {
      visible: !!av.att && !!av.att.image && inner.shows(av.att.image.url)
      app: av.app
      source: av.att && av.att.image ? av.imageSource(av.att.image.url) : ""
      natW: av.att && av.att.image ? av.att.image.w : 0
      natH: av.att && av.att.image ? av.att.image.h : 0
      maxW: Math.min(col.width, av.t.sp(400))
      onOpen: av.win.viewImage({ name: av.att.titleText || "image", full: av.att.image.url, thumb: av.att.image.url, w: av.att.image.w, h: av.att.image.h, external: true })
    }
    Flow {
      visible: !!av.att && av.att.actions.length > 0
      width: parent.width
      spacing: av.t ? av.t.sp(8) : 8
      Repeater {
        model: av.att ? av.att.actions : []
        delegate: SButton {
          required property var modelData
          app: av.app
          small: true
          text: modelData.label
          kind: modelData.style === "primary" ? "green" : (modelData.style === "danger" ? "danger" : "secondary")
          onClicked: if (av.pressHandler) av.pressHandler(modelData); else if (modelData.url) av.app.openUrl(modelData.url)
        }
      }
    }
    // Footer: its icon, its words, and the time (Slack's "| Today at 9:00 AM").
    Row {
      visible: !!av.att && (av.att.footer !== "" || !!av.att.when)
      width: parent.width
      spacing: av.t ? av.t.sp(6) : 6
      Image {
        id: footIcon
        visible: !!av.att && !!av.att.footerIcon && inner.shows(av.att.footerIcon)
        source: visible ? av.imageSource(av.att.footerIcon) : ""
        width: av.t ? av.t.sp(16) : 16; height: width
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        anchors.verticalCenter: parent.verticalCenter
      }
      RichText {
        width: Math.min(implicitWidth, parent.width - (footIcon.visible ? footIcon.width + parent.spacing : 0))
        app: av.app
        html: !av.att ? "" : av.att.footer + (av.att.when ? (av.att.footer !== "" ? " | " : "") + av.att.when : "")
        size: av.t ? av.t.fsTiny + 1 : 11
        color: av.t ? av.t.fgDim : "gray"
        anchors.verticalCenter: parent.verticalCenter
        onLink: url => av.linkHandler(url)
      }
    }
  }
}
