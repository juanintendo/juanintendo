Unicode true
RequestExecutionLevel user
!include "MUI2.nsh"
!include "x64.nsh"
Name "Jodaracers Órbita"
OutFile "../build/Instalar-Jodaracers.exe"
InstallDir "$LOCALAPPDATA\Programs\Jodaracers"
SetCompressor /SOLID lzma
SetCompressorDictSize 16
ShowInstDetails show
VIProductVersion "0.4.0.0"
VIAddVersionKey "ProductName" "Jodaracers Órbita"
VIAddVersionKey "FileDescription" "Instalador de Jodaracers"
VIAddVersionKey "FileVersion" "0.4.0"
VIAddVersionKey "LegalCopyright" "Jodagráfica"
!define APPKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Jodaracers"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TEXT "Vas a instalar Jodaracers Órbita para tu usuario en $INSTDIR. Cierra el juego antes de continuar.$\r$\n$\r$\nSe añadirá un acceso directo al menú Inicio."
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\Jodaracers.exe"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Spanish"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "Se necesita Windows de 64 bits."
    Abort
  ${EndIf}
FunctionEnd

Section
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  File "../build/windows/Jodaracers.exe"
  File "../GODOT-NOTICES.txt"
  File "../JUGAR.txt"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$SMPROGRAMS\Jodaracers.lnk" "$INSTDIR\Jodaracers.exe"
  WriteRegStr HKCU "${APPKEY}" "DisplayName" "Jodaracers Órbita"
  WriteRegStr HKCU "${APPKEY}" "DisplayVersion" "0.4.0"
  WriteRegStr HKCU "${APPKEY}" "DisplayIcon" "$INSTDIR\Jodaracers.exe"
  WriteRegStr HKCU "${APPKEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegDWORD HKCU "${APPKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${APPKEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\Jodaracers.lnk"
  Delete "$INSTDIR\Jodaracers.exe"
  Delete "$INSTDIR\GODOT-NOTICES.txt"
  Delete "$INSTDIR\JUGAR.txt"
  Delete "$INSTDIR\Desinstalar.exe"
  DeleteRegKey HKCU "${APPKEY}"
  RMDir "$INSTDIR"
SectionEnd
