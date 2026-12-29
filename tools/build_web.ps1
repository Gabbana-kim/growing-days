# 웹 테스트판 빌드: data/*.json 과 assets/ 를 web/ 폴더용으로 변환한다.
# 실행: powershell -ExecutionPolicy Bypass -File tools\build_web.ps1
# data/*.json 수치를 바꾼 뒤 다시 실행하면 웹판에도 그대로 반영된다. (원본은 건드리지 않음)
param([switch]$DataOnly)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$web = Join-Path $root 'web'
$out = Join-Path $web 'assets'
New-Item -ItemType Directory -Force $out, (Join-Path $web 'js') | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false

# ---- 1) 게임 데이터
$parts = foreach ($n in 'buildings','items','recipes','logistics','economy','zones','characters','residents','tutorial','quest') {
  '"' + $n + '": ' + [IO.File]::ReadAllText("$root\data\$n.json", $utf8)
}
[IO.File]::WriteAllText("$web\js\data.js", "// 자동 생성 파일 (tools/build_web.ps1) - 직접 고치지 말고 data/*.json 을 고치세요.`nvar GD_DATA = {`n" + ($parts -join ",`n") + "`n};`n", $utf8)
Write-Host 'data.js OK'
if ($DataOnly) { return }

# ---- 2) 그림: 투명 여백 제거 + 축소
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Drawing; using System.Drawing.Imaging; using System.Drawing.Drawing2D; using System.Runtime.InteropServices;
public static class Img {
  static Rectangle Opaque(Bitmap b) {
    var d = b.LockBits(new Rectangle(0,0,b.Width,b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    var buf = new byte[d.Stride*b.Height]; Marshal.Copy(d.Scan0, buf, 0, buf.Length); b.UnlockBits(d);
    int x0=b.Width,y0=b.Height,x1=-1,y1=-1;
    for (int y=0;y<b.Height;y++) for (int x=0;x<b.Width;x++) if (buf[y*d.Stride+x*4+3] > 24) { if(x<x0)x0=x; if(x>x1)x1=x; if(y<y0)y0=y; if(y>y1)y1=y; }
    return x1<0 ? new Rectangle(0,0,b.Width,b.Height) : Rectangle.FromLTRB(x0,y0,x1+1,y1+1);
  }
  public static string Run(string src, string dst, int max, bool trim, bool jpg) {
    using (var b = new Bitmap(src)) {
      var r = trim ? Opaque(b) : new Rectangle(0,0,b.Width,b.Height);
      double k = Math.Min(1.0, (double)max/Math.Max(r.Width,r.Height));
      int w=Math.Max(1,(int)Math.Round(r.Width*k)), h=Math.Max(1,(int)Math.Round(r.Height*k));
      using (var o = new Bitmap(w,h,jpg?PixelFormat.Format24bppRgb:PixelFormat.Format32bppArgb)) {
        using (var g = Graphics.FromImage(o)) using (var ia = new ImageAttributes()) {
          ia.SetWrapMode(WrapMode.TileFlipXY); g.CompositingMode=CompositingMode.SourceCopy;
          g.InterpolationMode = k<1 ? InterpolationMode.HighQualityBicubic : InterpolationMode.NearestNeighbor; g.PixelOffsetMode=PixelOffsetMode.HighQuality;
          g.DrawImage(b, new Rectangle(0,0,w,h), r.X,r.Y,r.Width,r.Height, GraphicsUnit.Pixel, ia);
        }
        if (jpg) { var p=new EncoderParameters(1); p.Param[0]=new EncoderParameter(Encoder.Quality, 88L);
          foreach (var c in ImageCodecInfo.GetImageEncoders()) if (c.MimeType=="image/jpeg") o.Save(dst,c,p); }
        else o.Save(dst, ImageFormat.Png);
      }
      return w+"x"+h;
    }
  }
}
'@
$a = "$root\assets"
$jobs = @()
function Add-Job2($src, $dst, $max, $trim = $true, $jpg = $false) { $script:jobs += ,@($src, $dst, $max, $trim, $jpg) }
# 게임 데이터(buildings.json)에 있는 시설의 그림만 넣는다. 목장(ranch)은 소·닭 통합 그림(farm)을 쓴다.
$ids = @(([IO.File]::ReadAllText("$root\data\buildings.json", $utf8) | ConvertFrom-Json).buildings | ForEach-Object { $_.building_id })
Get-ChildItem "$a\buildings\*.png" | Where-Object { $_.Name -eq 'construction_site.png' -or $ids -contains ($_.BaseName -replace '_lv\d+$', '') } | ForEach-Object { Add-Job2 $_.FullName $_.Name 520 }
foreach ($n in 1..3) { Add-Job2 "$a\buildings\farm_lv0$n.png" "ranch_lv0$n.png" 520 }
Get-ChildItem "$a\decorations\*.png" | ForEach-Object { Add-Job2 $_.FullName $_.Name 256 }
Get-ChildItem "$a\items\*.png", "$a\crops\*.png" | ForEach-Object { Add-Job2 $_.FullName $_.Name 128 $false }
foreach ($n in 'npc_baker','npc_farmer','npc_miller') { Add-Job2 "$a\characters\$n.png" "$n.png" 64 $false }
foreach ($n in 'npc_baker','npc_farmer','npc_miller','protagonist') { Add-Job2 "$a\characters\sprites\${n}_walk.png" "${n}_walk.png" 256 $false }
Add-Job2 "$a\effects\effect_rare_item_acquire.png" 'effect_rare_item_acquire.png' 512 $false
Add-Job2 "$a\characters\portrait_hwangbori.png" 'portrait_npc_farmer.png' 320
Add-Job2 "$a\characters\portraits\portrait_todam.png" 'portrait_npc_baker.png' 320
Add-Job2 "$a\characters\portraits\portrait_protagonist.png" 'portrait_protagonist.png' 320
foreach ($n in 'grass_tileset','dirt_tileset','farmland_tileset','placement_valid','placement_invalid') { Add-Job2 "$a\tiles\$n.png.png" "$n.png" 128 $false }
foreach ($n in 'hud_currency_panel','hud_level_panel','hud_population_panel','bottom_menu_panel') { Add-Job2 "$a\ui\$n.png" "$n.png" 864 $false }
foreach ($n in 'icon_build','icon_trade','icon_quest','icon_settings','icon_locked','icon_add_building','button_close') { Add-Job2 "$a\ui\$n.png" "$n.png" 128 }
foreach ($n in 'button_normal','button_disabled','dialogue_panel','item_slot') { Add-Job2 "$a\ui\$n.png" "$n.png" 480 }
Add-Job2 "$a\ui\offline_reward_panel.png" 'offline_reward_panel.png' 900
foreach ($n in 'game_logo','start_button','loading_bar_fill','loading_bar_frame') { Add-Job2 "$a\ui\title\$n.png" "$n.png" 900 }
Add-Job2 "$a\ui\title\app_icon.png" 'app_icon.png' 192 $false
Add-Job2 "$a\ui\title\title_background.png" 'title_background.jpg' 1600 $false $true
Add-Job2 "$a\ui\title\loading_background.png" 'loading_background.jpg' 1600 $false $true
Add-Job2 "$a\map\map_village_stage1.png" 'map_village_stage1.jpg' 4000 $false $true
foreach ($n in 'map_production','map_cultivation') { Add-Job2 "$a\maps\$n.png" "$n.jpg" 4000 $false $true }
foreach ($j in $jobs) { $s = [Img]::Run($j[0], "$out\$($j[1])", $j[2], $j[3], $j[4]); Write-Host "$($j[1]) $s" }
# 게임이 읽을 그림 목록
$names = ($jobs | ForEach-Object { '"' + $_[1] + '"' }) -join ','
[IO.File]::WriteAllText("$web\js\asset_list.js", "// 자동 생성 파일 (tools/build_web.ps1)`nvar GD_ASSETS = [$names];`n", $utf8)

# ---- 3) 음악: wav -> m4a (Windows 내장 변환기)
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder,Windows.Media.Transcoding,ContentType=WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile,Windows.Media.MediaProperties,ContentType=WindowsRuntime]
$ext = [System.WindowsRuntimeSystemExtensions].GetMethods()
$opM = $ext | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
$acM = $ext | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' } | Select-Object -First 1
function Wait-Op($op, $type) { $t = $opM.MakeGenericMethod($type).Invoke($null, @($op)); $t.Wait(); $t.Result }
$music = "$out\music"; New-Item -ItemType Directory -Force $music | Out-Null
$dir = Wait-Op ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($music)) ([Windows.Storage.StorageFolder])
foreach ($w in Get-ChildItem "$root\music\*.wav") {
  $name = ($w.BaseName -replace '_\d{4}-.*$', '') + '.m4a'
  if (Test-Path "$music\$name") { continue }
  $in = Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($w.FullName)) ([Windows.Storage.StorageFile])
  $of = Wait-Op ($dir.CreateFileAsync($name, [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
  $prof = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateM4a([Windows.Media.MediaProperties.AudioEncodingQuality]::Medium)
  $tc = New-Object Windows.Media.Transcoding.MediaTranscoder
  $pr = Wait-Op ($tc.PrepareFileTranscodeAsync($in, $of, $prof)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
  if (-not $pr.CanTranscode) { Write-Warning "$name : $($pr.FailureReason)"; continue }
  $acM.MakeGenericMethod([double]).Invoke($null, @($pr.TranscodeAsync())).Wait()
  Write-Host "$name OK"
}
