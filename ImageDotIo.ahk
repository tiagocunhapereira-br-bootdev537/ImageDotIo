/*
    ImageDotIo - Open-Source Image-to-Tank Converter for Havre.io
    Copyright (C) 2026
    Licensed under the GNU General Public License v3.0 (GPL-3.0)
    https://gnu.org
*/

#Requires AutoHotkey v2.0
#SingleInstance Force

TARGET_SCALE := 2.0
BASE_GAP_RATIO := 65 ; Matches 0.1 radiusFactor -> 6.5 offset gap (zero seams)

myGui := Gui(, "ImageDotIo - Image to Havre.io Tank (GPL v3.0)")
myGui.SetFont("s10", "Segoe UI")

myGui.Add("Text", "xm ym", "Image File:")
edtPath := myGui.Add("Edit", "xm y+5 w320 ReadOnly")
btnBrowse := myGui.Add("Button", "x+8 yp-1 w80", "Browse...")
btnBrowse.OnEvent("Click", SelectImage)

myGui.Add("Text", "xm y+15", "Speed Level / Scrunch (1 = Full 1:1, 2+ = Merge scrunch² pixels):")
edtScrunch := myGui.Add("Edit", "xm y+5 w100 Number", "1")
myGui.Add("UpDown", "Range1-512", 1)

btnAutoFit := myGui.Add("Button", "x+10 yp-1 w145", "Auto-Fit <= 255 Layers")
btnAutoFit.OnEvent("Click", AutoFitScrunch)

chkSharp := myGui.Add("Checkbox", "xm y+12 Checked", "Sharp Pixel Art mode (no blurry color blending)")
chkUseImgName := myGui.Add("Checkbox", "xm y+8 Checked", "Use image filename as tank name")

btnOK := myGui.Add("Button", "xm y+18 w100 Default", "OK")
btnOK.OnEvent("Click", RunConversion)
btnCancel := myGui.Add("Button", "x+10 yp w100", "Cancel")
btnCancel.OnEvent("Click", (*) => ExitApp())

myGui.Show()

SelectImage(*) {
    selected := FileSelect(1, , "Select an Image", "Images (*.png; *.jpg; *.jpeg; *.bmp; *.gif)")
    if (selected != "")
        edtPath.Value := selected
}

AutoFitScrunch(*) {
    imgPath := edtPath.Value
    if (imgPath = "" || !FileExist(imgPath)) {
        MsgBox("Select an image first so I can calculate the best Scrunch!", "Missing Image", "Icon!")
        return
    }
    gdipToken := GdipStartup()
    pBitmap := 0
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", imgPath, "Ptr*", &pBitmap)
    if (!pBitmap) {
        GdipShutdown(gdipToken)
        return
    }
    w := 0, h := 0
    DllCall("gdiplus\GdipGetImageWidth", "Ptr", pBitmap, "UInt*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "Ptr", pBitmap, "UInt*", &h)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", pBitmap)
    GdipShutdown(gdipToken)

    s := 1
    while (Ceil(w / s) * Ceil(h / s) > 255)
        s++
    edtScrunch.Value := s
}
RunConversion(*) {
    imgPath := edtPath.Value
    if (imgPath = "" || !FileExist(imgPath)) {
        MsgBox("Please select a valid image file first.", "Missing Image", "Icon!")
        return
    }

    scrunch := Integer(edtScrunch.Value)
    if (scrunch < 1)
        scrunch := 1

    sharpMode := chkSharp.Value
    SplitPath(imgPath, , &dir, , &nameNoExt)
    outJsonPath := dir "\" nameNoExt ".json"
    tankName := chkUseImgName.Value ? nameNoExt : "Template"

    gdipToken := GdipStartup()
    pBitmap := 0
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", imgPath, "Ptr*", &pBitmap)
    if (!pBitmap) {
        GdipShutdown(gdipToken)
        MsgBox("Failed to load image via GDI+.", "Error", "IconX")
        return
    }

    origW := 0, origH := 0
    DllCall("gdiplus\GdipGetImageWidth", "Ptr", pBitmap, "UInt*", &origW)
    DllCall("gdiplus\GdipGetImageHeight", "Ptr", pBitmap, "UInt*", &origH)

    grid := Map()
    procH := 0, procW := 0
    y := 0
    while (y < origH) {
        row := Map()
        colIdx := 0, x := 0
        while (x < origW) {
            if (sharpMode) {
                sx := Min(x + Floor(scrunch / 2), origW - 1)
                sy := Min(y + Floor(scrunch / 2), origH - 1)
                argb := 0
                DllCall("gdiplus\GdipBitmapGetPixel", "Ptr", pBitmap, "Int", sx, "Int", sy, "UInt*", &argb)
                row.Set(colIdx, {a: (argb >> 24) & 0xFF, r: (argb >> 16) & 0xFF, g: (argb >> 8) & 0xFF, b: argb & 0xFF})
            } else {
                sumA := 0, sumR := 0, sumG := 0, sumB := 0, count := 0, dy := 0
                while (dy < scrunch && (y + dy) < origH) {
                    dx := 0
                    while (dx < scrunch && (x + dx) < origW) {
                        argb := 0
                        DllCall("gdiplus\GdipBitmapGetPixel", "Ptr", pBitmap, "Int", x + dx, "Int", y + dy, "UInt*", &argb)
                        sumA += (argb >> 24) & 0xFF
                        sumR += (argb >> 16) & 0xFF
                        sumG += (argb >> 8) & 0xFF
                        sumB += argb & 0xFF
                        count++, dx++
                    }
                    dy++
                }
                row.Set(colIdx, {a: Round(sumA / count), r: Round(sumR / count), g: Round(sumG / count), b: Round(sumB / count)})
            }
            colIdx++, x += scrunch
        }
        if (procW = 0)
            procW := colIdx
        grid.Set(procH, row)
        procH++, y += scrunch
    }

    DllCall("gdiplus\GdipDisposeImage", "Ptr", pBitmap)
    GdipShutdown(gdipToken)

    maxDim := Max(procW, procH)
    scaledRadius := Round(TARGET_SCALE / maxDim, 4)
    scaledStep   := Round(scaledRadius * BASE_GAP_RATIO, 4)

    centerX := Floor((procW - 1) / 2)
    centerY := Floor((procH - 1) / 2)

    visited := Map(), queue := Map()
    queue.Set(1, {gx: centerX, gy: centerY})
    qLen := 1
    visited.Set(centerX "," centerY, true)

    nl := Chr(10)
    qt := Chr(34)
    bs := Chr(92)
    layersJson := ""
    layerCount := 0
    dirs := [{dx: 1, dy: 0}, {dx: -1, dy: 0}, {dx: 0, dy: 1}, {dx: 0, dy: -1}]

    idx := 1
    while (idx <= qLen) {
        curr := queue.Get(idx), idx++
        gx := curr.gx, gy := curr.gy
        px := grid.Get(gy).Get(gx)

        if (px.a >= 128) {
            fo := Round((gx - centerX) * scaledStep, 4)
            so := Round((gy - centerY) * scaledStep, 4)
            if (layerCount > 0)
                layersJson .= "," nl

            layersJson .= "            {" nl
            layersJson .= "                " qt "type" qt ": 0," nl
            layersJson .= "                " qt "radiusFactor" qt ": " FormatNum(scaledRadius) "," nl
            layersJson .= "                " qt "vertices" qt ": 4," nl
            layersJson .= "                " qt "angle" qt ": 45," nl
            layersJson .= "                " qt "color" qt ": 3," nl
            layersJson .= "                " qt "customColor" qt ": [" px.r ", " px.g ", " px.b "]," nl
            layersJson .= "                " qt "enableFill" qt ": true," nl
            layersJson .= "                " qt "enableOutline" qt ": false"
            if (fo != 0)
                layersJson .= "," nl "                " qt "xOffset" qt ": " FormatNum(fo)
            if (so != 0)
                layersJson .= "," nl "                " qt "yOffset" qt ": " FormatNum(so)
            layersJson .= nl "            }"
            layerCount++
        }

        for d in dirs {
            nx := gx + d.dx, ny := gy + d.dy
            if (nx >= 0 && nx < procW && ny >= 0 && ny < procH) {
                key := nx "," ny
                if (!visited.Has(key)) {
                    visited.Set(key, true), qLen++
                    queue.Set(qLen, {gx: nx, gy: ny})
                }
            }
        }
    }

    safeName := StrReplace(StrReplace(tankName, bs, bs bs), qt, bs qt)
    finalJson := "{" nl
        . "    " qt "isStartingTank" qt ": true," nl
        . "    " qt "advancedObjectDef" qt ": {" nl
        . "        " qt "canRotate" qt ": true," nl
        . "        " qt "allowRecentering" qt ": true," nl
        . "        " qt "renderingLayers" qt ": [" nl layersJson nl "        ]," nl
        . "        " qt "reCenteringOffset" qt ": -22.5" nl
        . "    }," nl
        . "    " qt "key" qt ": " qt "tank" qt "," nl
        . "    " qt "name" qt ": " qt safeName qt "," nl
        . "    " qt "upgradeKeys" qt ": [" qt "twin" qt ", " qt "sniper" qt ", " qt "machineGun" qt ", " qt "flankGuard" qt ", " qt "smasher" qt ", " qt "autoTank" qt "]," nl
        . "    " qt "botAISettings" qt ": { " qt "aiType" qt ": 10 }" nl "}" nl

    if FileExist(outJsonPath)
        FileDelete(outJsonPath)
    FileAppend(finalJson, outJsonPath, "UTF-8-RAW")

    warnMsg := (layerCount > 255) ? (nl nl "WARNING: " layerCount " layers exceeds Havre.io's 255-layer limit! Try a higher Scrunch.") : ""
    MsgBox("Done! Generated " layerCount " rendering layers (Scrunch " scrunch "x)." nl "Saved to:" nl outJsonPath warnMsg, "Success", (layerCount > 255) ? "Icon!" : "Iconi")
}

FormatNum(val) => (val = Integer(val)) ? String(Integer(val)) : RTrim(RTrim(String(val), "0"), ".")

GdipStartup() {
    DllCall("LoadLibrary", "Str", "gdiplus")
    si := Buffer(24, 0), NumPut("UInt", 1, si, 0), token := 0
    DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0)
    return token
}

GdipShutdown(token) => DllCall("gdiplus\GdiplusShutdown", "Ptr", token)
