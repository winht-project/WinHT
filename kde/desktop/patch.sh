#!/bin/sh
# Gives the desktop Windows 11's right-click menu and icon highlights. Plasma's desktop is a QML
# package, and a copy of it in your home folder takes its place, so this
# copies Plasma's own and adds DesktopMenu.qml to it. Plasma runs this at every
# login (from ~/.config/plasma-workspace/env), so the copy follows Plasma
# updates. When Plasma has changed too much for the change to fit, the copy is
# removed and the desktop is KDE's own again.
#   patch.sh          make the copy
#   patch.sh remove   remove it
set -u

data=${XDG_DATA_HOME:-$HOME/.local/share}
here=$(cd "$(dirname "$0")" && pwd)
to=$data/plasma/plasmoids/org.kde.desktopcontainment
mark=$to/contents/ui/winht/DesktopMenu.qml

remove() {
  # Only a copy that WinHT made.
  if [ -f "$mark" ]; then rm -rf "$to"; fi
}

if [ "${1:-}" = remove ]; then
  remove
  exit 0
fi

from=
for dir in $(echo "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" | tr : ' '); do
  if [ "$dir" != "$data" ] && [ -f "$dir/plasma/plasmoids/org.kde.desktopcontainment/contents/ui/FolderView.qml" ]; then
    from=$dir/plasma/plasmoids/org.kde.desktopcontainment
    break
  fi
done
if [ -z "$from" ]; then
  remove
  exit 0
fi
# Someone else's copy: leave it alone.
if [ -d "$to" ] && [ ! -f "$mark" ]; then exit 0; fi

# Where a right-click on empty desktop goes on to KDE's menu.
anchor='if (!dir.usedByContainment && !dir.creatingNewItems) {'
if [ "$(grep -cF "$anchor" "$from/contents/ui/FolderView.qml")" != 1 ]; then
  remove
  exit 0
fi

temp=$(mktemp -d) || exit 0
cp -R "$from" "$temp/package"
mkdir -p "$temp/package/contents/ui/winht"
cp "$here/DesktopMenu.qml" "$temp/package/contents/ui/winht/"
awk -v anchor="$anchor" '
  index($0, anchor) {
    indent = $0; sub(/[^ ].*/, "", indent)
    print indent "// WinHT: Windows 11'"'"'s menu, unless Shift is held (added by WinHT'"'"'s patch.sh)."
    print indent "if (dir.usedByContainment && !dir.creatingNewItems && !(mouse.modifiers & Qt.ShiftModifier)) {"
    print indent "    const winhtMenu = Qt.createComponent(Qt.resolvedUrl(\"winht/DesktopMenu.qml\"));"
    print indent "    // The click is in this handler'"'"'s own area, which sits inside main, so map from it."
    print indent "    const winhtPlace = main.Window.contentItem;"
    print indent "    if (winhtMenu.status === Component.Ready && winhtPlace && winhtMenu.createObject(winhtPlace, {folder: main, model: dir, config: Plasmoid.configuration, place: mapToItem(winhtPlace, mouse.x, mouse.y)}).open()) {"
    print indent "        mouse.accepted = true;"
    print indent "    } else if (winhtMenu.status === Component.Error) {"
    print indent "        console.warn(\"WinHT desktop menu:\", winhtMenu.errorString());"
    print indent "    }"
    print indent "}"
  }
  { print }
' "$from/contents/ui/FolderView.qml" >"$temp/package/contents/ui/FolderView.qml"

cp "$here/IconHighlight.qml" "$temp/package/contents/ui/winht/"

# Windows 11's icons: square highlights, no shadow under the icon, a tight
# dark shadow under the label, no folder preview arrow, and Windows' narrower
# columns. Each edit needs its
# line to appear exactly once; if Plasma changed and one doesn't, the icons
# stay KDE's own and the menu still works.
delegate=$from/contents/ui/FolderItemDelegate.qml
fits=yes
for line in 'import org.kde.private.desktopcontainment.folder as Folder' \
    'PlasmaExtras.Highlight {' \
    'root.GraphicsInfo.api === GraphicsInfo.OpenGL) {' \
    'renderShadow: main.isOnRootView && !renaming' \
    'if (Plasmoid.configuration.popups && !root.useListViewMode) {' \
    'x: root.useListViewMode ? 0 : Kirigami.Units.smallSpacing' \
    'return parent.width - (Kirigami.Units.smallSpacing * 2);' \
    'label.anchors.topMargin: Kirigami.Units.smallSpacing' \
    ': icon.height + label.implicitHeight + (Kirigami.Units.smallSpacing * 3)' \
    'return "white";'; do
  if [ "$(grep -cF "$line" "$delegate")" != 1 ]; then fits=no; fi
done
if [ "$(grep -c '^ *topMargin: Kirigami.Units.smallSpacing$' "$delegate")" != 1 ]; then fits=no; fi
width='const minIconWidth = Math.max(iconWidth, '
for line in "$width" 'cellWidth: {'; do
  if [ "$(grep -cF "$line" "$temp/package/contents/ui/FolderView.qml")" != 1 ]; then fits=no; fi
done
if [ "$(grep -cF '<entry name="iconSize"' "$temp/package/contents/config/main.xml")" != 1 ]; then fits=no; fi
if [ $fits = yes ]; then
  awk '
    index($0, "import org.kde.private.desktopcontainment.folder as Folder") {
      print; print "import \"winht\" as WinHT // added by WinHT'"'"'s patch.sh"; next
    }
    index($0, "PlasmaExtras.Highlight {") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "WinHT.IconHighlight { // WinHT: Windows 11'"'"'s highlight"
      print indent "    onDesktop: main.isOnRootView"
      next
    }
    index($0, "root.GraphicsInfo.api === GraphicsInfo.OpenGL) {") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "if (false) { // WinHT: Windows draws no shadow under desktop icons"
      next
    }
    index($0, "if (Plasmoid.configuration.popups && !root.useListViewMode) {") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "// WinHT: no folder preview arrow on desktop icons, as on Windows"
      print indent "if (Plasmoid.configuration.popups && !root.useListViewMode && !main.GridView.view.isRootView) {"
      next
    }
    index($0, "x: root.useListViewMode ? 0 : Kirigami.Units.smallSpacing") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "// WinHT: highlights 2 px apart, as on Windows"
      print indent "x: root.useListViewMode ? 0 : main.isOnRootView ? 1 : Kirigami.Units.smallSpacing"
      next
    }
    index($0, "return parent.width - (Kirigami.Units.smallSpacing * 2);") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "return parent.width - (main.isOnRootView ? 2 : Kirigami.Units.smallSpacing * 2); // WinHT"
      next
    }
    # Windows: 2 px above the icon, between icon and label, and below the label.
    /^ *topMargin: Kirigami.Units.smallSpacing$/ {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "topMargin: main.isOnRootView ? 2 : Kirigami.Units.smallSpacing // WinHT"
      next
    }
    index($0, "label.anchors.topMargin: Kirigami.Units.smallSpacing") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "label.anchors.topMargin: main.isOnRootView ? 2 : Kirigami.Units.smallSpacing // WinHT"
      next
    }
    index($0, ": icon.height + label.implicitHeight + (Kirigami.Units.smallSpacing * 3)") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent ": icon.height + label.implicitHeight + (main.isOnRootView ? 6 : Kirigami.Units.smallSpacing * 3) // WinHT"
      next
    }
    index($0, "return \"white\";") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "// WinHT: without shadows, Windows makes labels black on light wallpapers"
      print indent "return main.GridView.view.winhtDarkLabels ? \"black\" : \"white\";"
      next
    }
    index($0, "renderShadow: main.isOnRootView && !renaming") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "// WinHT: Settings > Personalization can turn label shadows off"
      print indent "renderShadow: main.isOnRootView && !renaming && Plasmoid.configuration.winhtLabelShadows"
      print indent "// WinHT: Windows'"'"' tight dark label shadow"
      print indent "layer.effect: DropShadow {"
      print indent "    verticalOffset: 1"
      print indent "    radius: 2.0"
      print indent "    samples: 5"
      print indent "    spread: 0.5"
      print indent "    color: Qt.rgba(0, 0, 0, 0.9)"
      print indent "}"
      next
    }
    { print }
  ' "$delegate" >"$temp/package/contents/ui/FolderItemDelegate.qml"
  # Columns 76 px apart with 74 px wide highlights, as on Windows; Large icons
  # and the Wide label setting make them wider.
  awk -v width="$width" '
    index($0, "cellWidth: {") {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "// WinHT: how bright the wallpaper is, for labels without shadows"
      print indent "readonly property bool winhtDarkLabels: isRootView && !Plasmoid.configuration.winhtLabelShadows && winhtWallpaper.paletteBrightness === Kirigami.ColorUtils.Light"
      print indent "Kirigami.ImageColors {"
      print indent "    id: winhtWallpaper"
      print indent "    source: gridView.isRootView && Plasmoid.wallpaperGraphicsObject ? Plasmoid.wallpaperGraphicsObject : null"
      print indent "}"
      print indent "Timer {"
      print indent "    id: winhtLook"
      print indent "    interval: 2000"
      print indent "    running: gridView.isRootView && !Plasmoid.configuration.winhtLabelShadows"
      print indent "    onTriggered: winhtWallpaper.update()"
      print indent "}"
      print indent "Connections {"
      print indent "    target: gridView.isRootView && Plasmoid.wallpaperGraphicsObject ? Plasmoid.wallpaperGraphicsObject.configuration : null"
      print indent "    ignoreUnknownSignals: true"
      print indent "    function onValueChanged() { winhtLook.restart(); }"
      print indent "}"
      print
      next
    }
    index($0, width) {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "// WinHT: Windows'"'"' column width (added by WinHT'"'"'s patch.sh)"
      print indent "const minIconWidth = Math.max(76, iconSize + 28, Kirigami.Units.iconSizes.small * ((Plasmoid.configuration.labelWidth * 2) + 2));"
      next
    }
    { print }
  ' "$temp/package/contents/ui/FolderView.qml" >"$temp/FolderView.qml"
  mv "$temp/FolderView.qml" "$temp/package/contents/ui/FolderView.qml"
  # Windows' Medium icons are 48 px; Plasma's default is 64 px.
  awk '
    /<entry name="iconSize"/ { inside = 1 }
    inside && /<default>3<\/default>/ { sub(/3/, "2"); inside = 0 }
    /<entry name="iconSize"/ {
      print "    <entry name=\"winhtLabelShadows\" type=\"Bool\">"
      print "      <label>WinHT: shadows under desktop icon labels (Settings > Personalization)</label>"
      print "      <default>true</default>"
      print "    </entry>"
    }
    { print }
  ' "$temp/package/contents/config/main.xml" >"$temp/main.xml" && mv "$temp/main.xml" "$temp/package/contents/config/main.xml"

  # Windows 11's dragged icons: the picture that follows the pointer shows the
  # icon faded and the label with no highlight (and its shadow only if label shadows are on). Plasma grabs
  # the icon as it looks, selected; this grabs a copy drawn the Windows way.
  # If Plasma changed and a line isn't there once, the picture stays KDE's.
  ui=$temp/package/contents/ui
  grab='loader.grabToImage(result => {'
  if [ "$(grep -c '^ *id: impl$' "$ui/FolderItemDelegate.qml")" = 1 ] \
      && [ "$(grep -cF "$grab" "$ui/FolderItemDelegate.qml")" = 1 ]; then
    cp "$here/DragFace.qml" "$ui/winht/"
    awk -v grab="$grab" '
      /^ *id: impl$/ {
        indent = $0; sub(/[^ ].*/, "", indent)
        print
        print ""
        print indent "// WinHT: how this icon looks while dragged (added by WinHT'"'"'s patch.sh)"
        print indent "readonly property Item winhtDragFace: winhtFace"
        print indent "WinHT.DragFace {"
        print indent "    id: winhtFace"
        print indent "    anchors.fill: parent"
        print indent "    sourceIcon: icon"
        print indent "    sourceLabel: label"
        print indent "}"
        next
      }
      index($0, grab) {
        indent = $0; sub(/[^ ].*/, "", indent)
        print indent "// WinHT: grab the Windows look on the desktop"
        print indent "const winhtDrag = main.isOnRootView && loader.item && loader.item.winhtDragFace;"
        print indent "(winhtDrag ? loader.item.winhtDragFace.prepare() : loader).grabToImage(result => {"
        next
      }
      { print }
    ' "$ui/FolderItemDelegate.qml" >"$temp/FolderItemDelegate.qml"
    mv "$temp/FolderItemDelegate.qml" "$ui/FolderItemDelegate.qml"
  fi

  # Windows 11 leaves a dragged icon where it was until you drop it. Plasma
  # marks dragged icons blank and hides them; empty places in the grid are
  # blank too, but have no icon (their name reads "undefined").
  keep='active: !main.blank'
  if [ "$(grep -c "^ *$keep\$" "$ui/FolderItemDelegate.qml")" = 1 ]; then
    awk -v keep="$keep" '
      $0 ~ "^ *" keep "$" {
        indent = $0; sub(/[^ ].*/, "", indent)
        print indent "// WinHT: keep a dragged desktop icon in place, as on Windows (empty places have no icon)"
        print indent "active: !main.blank || (main.isOnRootView && main.decoration !== undefined && main.decoration !== null && main.display !== \"undefined\")"
        next
      }
      { print }
    ' "$ui/FolderItemDelegate.qml" >"$temp/FolderItemDelegate.qml"
    mv "$temp/FolderItemDelegate.qml" "$ui/FolderItemDelegate.qml"
  fi

  # Windows 11 shows a dragged icon unselected until you drop it.
  frame='active: impl.hovered || main.selected'
  if [ "$(grep -c "^ *$frame\$" "$ui/FolderItemDelegate.qml")" = 1 ]; then
    awk -v frame="$frame" '
      { line = $0; sub(/^ */, "", line) }
      line == frame {
        indent = $0; sub(/[^ ].*/, "", indent)
        print indent "// WinHT: no highlight on a desktop icon while it is dragged, as on Windows"
        print indent "active: (impl.hovered || main.selected) && !(main.isOnRootView && main.blank)"
        next
      }
      { print }
    ' "$ui/FolderItemDelegate.qml" >"$temp/FolderItemDelegate.qml"
    mv "$temp/FolderItemDelegate.qml" "$ui/FolderItemDelegate.qml"
  fi
fi

# The Recycle Bin's own Windows 11 menu, for a right-click on its desktop icon.
# If Plasma changed and the line isn't there once, it gets KDE's menu.
bin='gridView.currentIndex = hoveredItem.index;'
if [ "$(grep -cF "$bin" "$temp/package/contents/ui/FolderView.qml")" = 1 ]; then
  awk -v anchor="$bin" '
    { print }
    index($0, anchor) {
      indent = $0; sub(/[^ ].*/, "", indent)
      print indent "// WinHT: the Recycle Bin'"'"'s menu, unless Shift is held (added by WinHT'"'"'s patch.sh)."
      print indent "if ((mouse.buttons & Qt.RightButton) && hoveredItem.linkDestinationUrl === \"trash:/\" && !(mouse.modifiers & Qt.ShiftModifier)) {"
      print indent "    const winhtBin = Qt.createComponent(Qt.resolvedUrl(\"winht/DesktopMenu.qml\"));"
      print indent "    const winhtBinPlace = main.Window.contentItem;"
      print indent "    if (winhtBin.status === Component.Ready && winhtBinPlace && winhtBin.createObject(winhtBinPlace, {kind: \"recycle-bin\", folder: main, model: dir, config: Plasmoid.configuration, place: listener.mapToItem(winhtBinPlace, mouse.x, mouse.y)}).open()) {"
      print indent "        pressedItem.hideToolTip();"
      print indent "        clearPressState();"
      print indent "        mouse.accepted = true;"
      print indent "        main.pressed();"
      print indent "        return;"
      print indent "    } else if (winhtBin.status === Component.Error) {"
      print indent "        console.warn(\"WinHT Recycle Bin menu:\", winhtBin.errorString());"
      print indent "    }"
      print indent "}"
    }
  ' "$temp/package/contents/ui/FolderView.qml" >"$temp/FolderView.qml"
  mv "$temp/FolderView.qml" "$temp/package/contents/ui/FolderView.qml"
fi

# Swap the new copy in only once it is whole.
rm -rf "$to"
mkdir -p "${to%/*}"
mv "$temp/package" "$to"
rm -rf "$temp"
