import QtQuick

// Reads a tiny copy of the wallpaper and averages it.
Canvas {
    id: canvas

    readonly property string source: Wallpaper.picture

    width: 16
    height: 9
    opacity: 0
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    function load() {
        if (!available || !source) return;
        // Small enough that a JPEG is never unpacked at its full size.
        loadImage(source, Qt.size(64, 36));
        look();
    }

    function look() {
        if (isImageLoaded(source)) requestPaint();
        else if (isImageError(source)) Qt.callLater(Wallpaper.finish, Wallpaper.none);
    }

    onAvailableChanged: load()
    onSourceChanged: load()
    onImageLoaded: look()
    onPaint: {
        if (!source || !isImageLoaded(source)) return;
        const context = getContext("2d");
        context.drawImage(source, 0, 0, width, height);
        const data = context.getImageData(0, 0, width, height).data;
        const sum = [0, 0, 0];
        for (let i = 0; i < data.length; i += 4)
            for (let c = 0; c < 3; c++) sum[c] += data[i + c];
        const colour = sum.map(value => value * 4 / data.length / 255);
        Qt.callLater(Wallpaper.finish, Qt.rgba(...colour, 1));
    }
}
