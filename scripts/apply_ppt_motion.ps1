param(
    [string]$PptxPath = "d:\current project\gri\document\GRI_APP_Presentation.pptx",
    [string]$PdfPath = "d:\current project\gri\document\GRI_APP_Presentation.pdf",
    [string]$PreviewDir = "C:\Users\vijay\.gemini\antigravity\brain\6fa5278b-4747-4b8c-835e-b7b30dad356b\scratch\ppt_previews_v3"
)

New-Item -ItemType Directory -Force -Path $PreviewDir | Out-Null

$ppt = New-Object -ComObject PowerPoint.Application
$pres = $ppt.Presentations.Open($PptxPath, $false, $false, $false)

# PowerPoint constants
$ppEffectFadeSmoothly = 3849
$ppEffectPushFromRight = 3853
$msoAnimEffectFade = 10
$msoAnimTriggerWithPrevious = 2

$slideIndex = 0
foreach ($slide in $pres.Slides) {
    $slideIndex++

    # 1. Slide Transition
    $tr = $slide.SlideShowTransition
    if ($slideIndex -in @(1, 2, 14, 15)) {
        $tr.EntryEffect = $ppEffectFadeSmoothly
    } else {
        $tr.EntryEffect = $ppEffectPushFromRight
    }
    $tr.Duration = 0.55

    # 2. Clear any existing animations
    $seq = $slide.TimeLine.MainSequence
    while ($seq.Count -gt 0) {
        $seq.Item(1).Delete()
    }

    # 3. Add staggered auto-play Fade entrance animations to substantive shapes
    $delay = 0.08
    foreach ($shp in $slide.Shapes) {
        # Skip thin decorative divider lines (< 0.09 in height or width) and footer chrome (Top > 500 pt)
        if ($shp.Height -lt 7 -or $shp.Width -lt 7) { continue }
        if ($slideIndex -gt 1 -and $slideIndex -lt 15 -and $shp.Top -gt 495) { continue }
        if ($slideIndex -gt 1 -and $slideIndex -lt 15 -and $shp.Top -lt 98) { continue }

        $eff = $seq.AddEffect($shp, $msoAnimEffectFade, 0, $msoAnimTriggerWithPrevious)
        $eff.Timing.Duration = 0.45
        $eff.Timing.TriggerDelayTime = [math]::Round($delay, 2)
        if ($delay -lt 0.70) {
            $delay += 0.07
        }
    }
}

$pres.Save()
$pres.SaveAs($PreviewDir, 18) # ppSaveAsPNG
$pres.SaveAs($PdfPath, 32)    # ppSaveAsPDF

# Verification summary
$animatedSlides = 0
foreach ($slide in $pres.Slides) {
    if ($slide.TimeLine.MainSequence.Count -gt 0 -and $slide.SlideShowTransition.EntryEffect -ne 0) {
        $animatedSlides++
    }
}
Write-Host "Total slides: $($pres.Slides.Count) | Slides with transitions + motion: $animatedSlides"

$pres.Close()
$ppt.Quit()
[System.Runtime.Interopservices.Marshal]::ReleaseComObject($ppt) | Out-Null
