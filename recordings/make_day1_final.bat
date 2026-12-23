@echo off
cd /d "%~dp0"
set "STEP=day1_bat_steps.txt"
echo [%date% %time%] 1 start > "%STEP%"
echo Step 1: start

set "BIN=%LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.1-full_build\bin"
set "FF=%BIN%\ffmpeg.exe"
if not exist "%FF%" set "FF=ffmpeg"

rem ---- background music (change file name here to try another song) ----
set "MUSIC=..\music\Pixel_Crafting_2026-12-19T033724.wav"
rem ---- music volume (1.0 = original) ----
set "VOL=0.8"

if not exist "%MUSIC%" (
  echo Music file not found: %MUSIC%
  pause
  exit /b 1
)

rem ---- broken-text screenshot (shown 22~30 sec) ----
rem Copies the Desktop jpg whose name contains the Korean word for "broken"
rem (no Korean letters in this file, so cmd can read it safely)
set "SHOT=text_broken.jpg"
set "SHOT_FROM=22"
set "SHOT_TO=30"
if not exist "%SHOT%" powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=[Environment]::GetFolderPath('Desktop'); $n=[string][char]0xAE68+[char]0xC9D0; $f=Get-ChildItem -LiteralPath $d -Filter *.jpg | Where-Object { $_.Name -like ('*'+$n+'*') } | Select-Object -First 1; if ($f) { Copy-Item -LiteralPath $f.FullName -Destination 'text_broken.jpg' -Force }"
if not exist "%SHOT%" (
  echo Screenshot not found on Desktop.
  echo Put the image in this recordings folder and rename it to text_broken.jpg
  pause
  exit /b 1
)

echo [%time%] 2 music and screenshot OK >> "%STEP%"
echo Step 2: music and screenshot OK

rem ---- if the old video is open in a player, it cannot be replaced ----
if exist day1_final.mp4 del /q day1_final.mp4 2>nul
if exist day1_final.mp4 (
  echo [%time%] 3 FAILED - day1_final.mp4 is open in another program >> "%STEP%"
  echo.
  echo day1_final.mp4 is open in a video player. Close the player and run again.
  pause
  exit /b 1
)
echo [%time%] 3 old video removed >> "%STEP%"
echo Step 3: old video removed

rem ---- final length in seconds (Shorts = 60) ----
set "LEN=60"
set /a FADE=LEN-3
set "AF=volume=%VOL%,afade=t=in:d=1,afade=t=out:st=%FADE%:d=3"

set "FFREPORT=file=day1_ffmpeg_log.txt:level=32"
echo Making day1_final.mp4 - %LEN% sec, subtitles + music + screenshot ...
"%FF%" -y -report -fflags +genpts -i day1_play.avi -stream_loop -1 -i "%MUSIC%" -loop 1 -i "%SHOT%" -t %LEN% ^
 -filter_complex "[0:v]scale=1080:1920:flags=lanczos,setsar=1[bg];[2:v]scale=1080:-2:flags=lanczos,setsar=1[img];[bg][img]overlay=(W-w)/2:(H-h)/2:enable='between(t,%SHOT_FROM%,%SHOT_TO%)'[ov];[ov]subtitles=day1_subs.srt:charenc=UTF-8:force_style='FontName=Malgun Gothic,FontSize=20,Bold=1,PrimaryColour=&H00FFFFFF,OutlineColour=&H00000000,BorderStyle=1,Outline=2,Shadow=1,MarginV=25'[vout]" ^
 -map "[vout]" -map 1:a:0 ^
 -af "%AF%" ^
 -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p ^
 -c:a aac -b:a 192k -movflags +faststart ^
 day1_final.mp4

if errorlevel 1 (
  echo [%time%] 4 FAILED in ffmpeg >> "%STEP%"
  echo.
  echo FAILED. Tell Bueong - the log is day1_ffmpeg_log.txt
) else (
  echo [%time%] 4 DONE >> "%STEP%"
  echo.
  echo DONE: %~dp0day1_final.mp4
)
pause
