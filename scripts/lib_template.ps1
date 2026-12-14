# lib_template.ps1 — token-light verification helpers (dot-source from worker/test scripts).
# Canonical frame: client area resized to 1280x720. Templates are stored at canonical resolution.
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
public class TemplateMatcher {
  static double[,] Gray(Bitmap bmp) {
    int w = bmp.Width, h = bmp.Height;
    double[,] g = new double[w, h];
    BitmapData data = bmp.LockBits(new Rectangle(0,0,w,h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    int stride = data.Stride;
    byte[] buf = new byte[stride * h];
    System.Runtime.InteropServices.Marshal.Copy(data.Scan0, buf, 0, buf.Length);
    bmp.UnlockBits(data);
    for (int y = 0; y < h; y++) {
      int rowOff = y * stride;
      for (int x = 0; x < w; x++) {
        int i = rowOff + x * 4;
        double b = buf[i], gg = buf[i+1], r = buf[i+2];
        g[x,y] = (r * 0.299 + gg * 0.587 + b * 0.114) / 255.0;
      }
    }
    return g;
  }
  // Returns best SAD-based score in ROI. Score 1.0 = identical, lower = worse.
  public static double BestScore(Bitmap frame, Bitmap templ, int roiX, int roiY, int roiW, int roiH, out int bestX, out int bestY) {
    double[,] fg = Gray(frame);
    double[,] tg = Gray(templ);
    int tw = templ.Width, th = templ.Height;
    double best = -1; bestX = roiX; bestY = roiY;
    int x1 = Math.Min(roiX + roiW - tw, frame.Width - tw);
    int y1 = Math.Min(roiY + roiH - th, frame.Height - th);
    for (int y = roiY; y <= y1; y += 2) {
      for (int x = roiX; x <= x1; x += 2) {
        double sum = 0; int n = 0;
        for (int ty = 0; ty < th; ty += 2) {
          for (int tx = 0; tx < tw; tx += 2) {
            sum += Math.Abs(fg[x+tx, y+ty] - tg[tx, ty]); n++;
          }
        }
        double score = 1.0 - (sum / n);
        if (score > best) { best = score; bestX = x; bestY = y; }
      }
    }
    // local refine +-2 px at step 1
    int rx0 = Math.Max(roiX, bestX - 2), ry0 = Math.Max(roiY, bestY - 2);
    int rx1 = Math.Min(x1, bestX + 2), ry1 = Math.Min(y1, bestY + 2);
    for (int y = ry0; y <= ry1; y++) {
      for (int x = rx0; x <= rx1; x++) {
        double sum = 0; int n = 0;
        for (int ty = 0; ty < th; ty += 2) {
          for (int tx = 0; tx < tw; tx += 2) {
            sum += Math.Abs(fg[x+tx, y+ty] - tg[tx, ty]); n++;
          }
        }
        double score = 1.0 - (sum / n);
        if (score > best) { best = score; bestX = x; bestY = y; }
      }
    }
    return best;
  }
}
"@ -ReferencedAssemblies 'System.Drawing.dll' -ErrorAction SilentlyContinue

function ConvertTo-Canonical {
  param([System.Drawing.Bitmap]$WindowBmp, [int]$OffX = 11, [int]$OffY = 45, [int]$ClientW = 1280, [int]$ClientH = 720)
  $srcRect = New-Object System.Drawing.Rectangle $OffX, $OffY, $ClientW, $ClientH
  $canon = New-Object System.Drawing.Bitmap 1280, 720
  $g = [System.Drawing.Graphics]::FromImage($canon)
  $g.DrawImage($WindowBmp, (New-Object System.Drawing.Rectangle 0,0,1280,720), $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
  $g.Dispose()
  return $canon
}

function Test-Template {
  param([System.Drawing.Bitmap]$Canonical, [string]$TemplatePath, [int]$RoiX, [int]$RoiY, [int]$RoiW, [int]$RoiH)
  $templ = [System.Drawing.Bitmap]::FromFile($TemplatePath)
  $bx = 0; $by = 0
  $score = [TemplateMatcher]::BestScore($Canonical, $templ, $RoiX, $RoiY, $RoiW, $RoiH, [ref]$bx, [ref]$by)
  $templ.Dispose()
  return @{ Score = $score; X = $bx; Y = $by }
}

function Test-PixelProbe {
  param([System.Drawing.Bitmap]$Canonical, [int]$X, [int]$Y, [int]$R, [int]$G, [int]$B, [int]$Tol = 40)
  $sumR = 0.0; $sumG = 0.0; $sumB = 0.0; $n = 0
  for ($dy = -1; $dy -le 1; $dy++) {
    for ($dx = -1; $dx -le 1; $dx++) {
      $px = $Canonical.GetPixel($X + $dx, $Y + $dy)
      $sumR += $px.R; $sumG += $px.G; $sumB += $px.B; $n++
    }
  }
  $ar = $sumR / $n; $ag = $sumG / $n; $ab = $sumB / $n
  $dist = [Math]::Sqrt([Math]::Pow($ar - $R, 2) + [Math]::Pow($ag - $G, 2) + [Math]::Pow($ab - $B, 2))
  return @{ AvgR = [int]$ar; AvgG = [int]$ag; AvgB = [int]$ab; Distance = $dist; Pass = ($dist -le $Tol) }
}

function Get-CenterColor {
  param([System.Drawing.Bitmap]$Bmp, [int]$X, [int]$Y)
  $sumR = 0.0; $sumG = 0.0; $sumB = 0.0; $n = 0
  for ($dy = -1; $dy -le 1; $dy++) {
    for ($dx = -1; $dx -le 1; $dx++) {
      $px = $Bmp.GetPixel($X + $dx, $Y + $dy)
      $sumR += $px.R; $sumG += $px.G; $sumB += $px.B; $n++
    }
  }
  return @{ R = [int]($sumR / $n); G = [int]($sumG / $n); B = [int]($sumB / $n) }
}
