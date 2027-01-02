Unicode true
RequestExecutionLevel user
!include "MUI2.nsh"
!include "x64.nsh"
Name "Los Cremosos"
OutFile "../build/Instalar-Los-Cremosos.exe"
InstallDir "$LOCALAPPDATA\Programs\Los Cremosos"
SetCompressor /SOLID zlib
ShowInstDetails show
VIProductVersion "0.17.0.0"
VIAddVersionKey "ProductName" "Los Cremosos"
VIAddVersionKey "FileDescription" "Instalador de Los Cremosos"
VIAddVersionKey "FileVersion" "0.17.0"
VIAddVersionKey "LegalCopyright" "Jodagráfica"
!define APPKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Los Cremosos"
!define MUI_ICON "cremosos.ico"
!define MUI_UNICON "cremosos.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TEXT "Vas a instalar Los Cremosos para tu usuario en $INSTDIR. Cierra el juego antes de continuar.$\r$\n$\r$\nSe añadirá un acceso directo al menú Inicio."
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\Los-Cremosos.exe"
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
  File "../build/windows/Los-Cremosos.exe"
  File "../GODOT-NOTICES.txt"
  File "../JUGAR.txt"
  File "cremosos.ico"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$SMPROGRAMS\Los Cremosos.lnk" "$INSTDIR\Los-Cremosos.exe" "" "$INSTDIR\cremosos.ico"
  WriteRegStr HKCU "${APPKEY}" "DisplayName" "Los Cremosos"
  WriteRegStr HKCU "${APPKEY}" "DisplayVersion" "0.17.0"
  WriteRegStr HKCU "${APPKEY}" "DisplayIcon" "$INSTDIR\cremosos.ico"
  WriteRegStr HKCU "${APPKEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegDWORD HKCU "${APPKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${APPKEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\Los Cremosos.lnk"
  Delete "$INSTDIR\Los-Cremosos.exe"
  Delete "$INSTDIR\GODOT-NOTICES.txt"
  Delete "$INSTDIR\JUGAR.txt"
  Delete "$INSTDIR\cremosos.ico"
  Delete "$INSTDIR\Desinstalar.exe"
  DeleteRegKey HKCU "${APPKEY}"
  RMDir "$INSTDIR"
SectionEnd
